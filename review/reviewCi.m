function reviewCi(options)
%REVIEWCI  Numerics review harness (not product code): baseline, pre-pass, probes, speed, fault injection.
%
%   Runs on the CI runner from the review branch only. Prints every result
%   to the log with a fixed prefix (COV, LINT, PROBE, RESULT, PROF, TIME,
%   FI, THREADS) so it can be read without the artifacts. Restores path,
%   working folder, RNG, thread count and warning state. Never fails the
%   job because a probe fails: a failing defect probe is the expected
%   outcome.

    arguments
        options.Steps (1,:) string = ["baseline" "lint" "probes" "speed" "faults"]
        options.Mutations (1,1) string = ""
    end

    root = string(fileparts(fileparts(mfilename("fullpath"))));
    here = string(fileparts(mfilename("fullpath")));
    oldPath = path; oldDir = pwd; oldRng = rng; oldThreads = maxNumCompThreads; oldWarn = warning;
    cleanup = onCleanup(@() restoreAll(oldPath, oldDir, oldRng, oldThreads, oldWarn)); %#ok<NASGU>
    fprintf("REVIEW MATLAB %s | %s | cores %d | maxNumCompThreads %d | %s\n", version, ...
        computer, feature("numcores"), maxNumCompThreads, string(getenv("RUNNER_NAME")));
    try
        c = cpuinfo(); fprintf("REVIEW CPU %s\n", c.Name); %#ok<NOPRT>
    catch
        fprintf("REVIEW CPU %s\n", string(getenv("PROCESSOR_IDENTIFIER")));
    end

    if any(options.Steps == "baseline")
        step("baseline", @() baseline(root));
    end
    deps = fullfile(root, "deps", "gracefoReading");
    if isfolder(fullfile(deps, "+gracefoReading"))
        setupTimeSeriesPreparation(GracefoReading = deps, Save = false);
    else
        setupTimeSeriesPreparation(Save = false);
    end
    addpath(here); addpath(fullfile(root, "tests"));
    if any(options.Steps == "lint"),   step("lint",   @() lint(root)); end
    if any(options.Steps == "probes"), step("probes", @() probes(here)); end
    if any(options.Steps == "speed"),  step("speed",  @() speed()); end
    if any(options.Steps == "faults")
        m = options.Mutations;
        if m == "", m = fullfile(here, "mutations.json"); end
        step("faults", @() faults(root, m));
    end
end

function step(name, f)
    t0 = tic;
    fprintf("REVIEW STEP %s begin\n", name);
    try
        f();
    catch me
        fprintf("REVIEW STEP %s ERROR %s: %s\n", name, me.identifier, me.message);
        for k = 1:min(5, numel(me.stack))
            fprintf("   at %s line %d\n", me.stack(k).name, me.stack(k).line);
        end
    end
    fprintf("REVIEW STEP %s end %.1f s\n", name, toc(t0));
end

% ------------------------------------------------------------------ baseline
function baseline(root)
    out = fullfile(tempdir, "tspReviewArtifacts");
    if isfolder(out), rmdir(out, "s"); end
    mkdir(out);
    try
        timeSeriesPreparationCiGate(Suite = "unit", OutputDir = out, SearchDatabase = false);
        fprintf("BASELINE gate passed\n");
    catch me
        fprintf("BASELINE gate ERROR %s: %s\n", me.identifier, me.message);
    end
    f = fullfile(out, "coverage.xml");
    if ~isfile(f), fprintf("COV not produced\n"); return; end
    doc = readstruct(f, "FileType", "xml");
    pk = doc.packages.package;
    for p = 1:numel(pk)
        cl = pk(p).classes.class;
        for c = 1:numel(cl)
            fprintf("COV %s %.4f\n", string(cl(c).filenameAttribute), double(cl(c).line_rateAttribute));
        end
    end
    fprintf("COV TOTAL %.4f\n", double(doc.line_rateAttribute));
end

% ------------------------------------------------------------------ lint
function lint(root)
    files = dir(fullfile(root, "+timeSeriesPreparation", "**", "*.m"));
    for k = 1:numel(files)
        f = fullfile(files(k).folder, files(k).name);
        rel = erase(string(f), root + filesep);
        info = checkcode(f, "-cyc", "-struct");
        cyc = 0; other = strings(0, 1);
        for j = 1:numel(info)
            tok = regexp(info(j).message, "complexity of .* is (\d+)", "tokens", "once");
            if ~isempty(tok)
                cyc = max(cyc, str2double(tok{1}));
            else
                other(end + 1) = sprintf("%d:%s", info(j).line, info(j).message); %#ok<AGROW>
            end
        end
        fprintf("LINT %s | maxcyc %d | messages %d\n", rel, cyc, numel(other));
        for j = 1:numel(other)
            fprintf("LINTMSG %s | %s\n", rel, other(j));
        end
    end
end

% ------------------------------------------------------------------ probes
function probes(here)
    import matlab.unittest.TestRunner
    import matlab.unittest.TestSuite
    suite = TestSuite.fromFile(char(fullfile(here, "NumericsReviewProbes.m")));
    runner = TestRunner.withTextOutput("OutputDetail", matlab.unittest.Verbosity.Concise);
    r = runner.run(suite);
    for k = 1:numel(r)
        if r(k).Passed, s = "passed"; elseif r(k).Failed, s = "FAILED"; else, s = "incomplete"; end
        fprintf("RESULT %s | %s | %.2f s\n", r(k).Name, s, r(k).Duration);
    end
    fprintf("RESULT TOTAL %d passed + %d failed + %d incomplete = %d\n", ...
        nnz([r.Passed]), nnz([r.Failed]), nnz([r.Incomplete]), numel(r));
end

% ------------------------------------------------------------------ speed
function speed()
    % A realistic call: run on one synthetic ACT1B-like day at 1 Hz with a
    % reference at 0.1 Hz, the setting of TestIntegration/
    % syntheticTruthRecovered scaled to a day.
    [arc, ref, cfg, ~, bb, ss] = reviewSyntheticDay(86400);
    f = @() timeSeriesPreparation.run(arc, Reference = ref, Config = cfg, Bias = bb, Scale = ss);
    f(); % warm-up
    profile("clear"); profile("on");
    f();
    profile("off");
    p = profile("info");
    ft = p.FunctionTable;
    [~, order] = sort([ft.TotalTime], "descend");
    total = ft(order(1)).TotalTime;
    self = arrayfun(@(e) e.TotalTime - sum([e.Children.TotalTime]), ft);
    [~, so] = sort(self, "descend");
    fprintf("PROF total %.3f s\n", total);
    for k = 1:min(25, numel(so))
        e = ft(so(k));
        pk = NaN;
        if isfield(e, "PeakMem"), pk = e.PeakMem / 2^20; end
        fprintf("PROF self %.3f s (%.1f %%) | total %.3f s | calls %d | peak %.1f MiB | %s\n", ...
            self(so(k)), 100 * self(so(k)) / total, e.TotalTime, e.NumCalls, pk, e.FunctionName);
    end
    % hot lines of the top 5 self-time functions
    for k = 1:min(5, numel(so))
        e = ft(so(k));
        if isempty(e.ExecutedLines), continue; end
        [~, lo] = sort(e.ExecutedLines(:, 3), "descend");
        for j = 1:min(4, numel(lo))
            L = e.ExecutedLines(lo(j), :);
            fprintf("PROFLINE %s:%d | %.3f s | calls %d\n", e.FunctionName, L(1), L(3), L(2));
        end
    end
    % scaling
    for n = [21600 43200 86400 172800]
        [arc, ref, cfg, ~, bb, ss] = reviewSyntheticDay(n);
        f = @() timeSeriesPreparation.run(arc, Reference = ref, Config = cfg, Bias = bb, Scale = ss);
        f();
        ts = zeros(1, 5);
        for k = 1:5, t0 = tic; f(); ts(k) = toc(t0); end
        fprintf("TIME run n=%d | median %.4f s | min %.4f | max %.4f | threads %d\n", ...
            n, median(ts), min(ts), max(ts), maxNumCompThreads);
    end
    % threads: same call with one thread, bit-identity of outputs
    [arc, ref, cfg, ~, bb, ss] = reviewSyntheticDay(43200);
    a = timeSeriesPreparation.run(arc, Reference = ref, Config = cfg, Bias = bb, Scale = ss);
    old = maxNumCompThreads(1);
    b = timeSeriesPreparation.run(arc, Reference = ref, Config = cfg, Bias = bb, Scale = ss);
    ts = zeros(1, 3);
    for k = 1:3, t0 = tic; timeSeriesPreparation.run(arc, Reference = ref, Config = cfg, Bias = bb, Scale = ss); ts(k) = toc(t0); end
    maxNumCompThreads(old);
    fprintf("TIME run n=43200 threads=1 | median %.4f s\n", median(ts));
    reportDiff("THREADS run.arc.obs", a.arc.obs, b.arc.obs);
    reportDiff("THREADS run.arc.weights", a.arc.weights, b.arc.weights);
    if isfield(a.diagnostics, "noise") && isfield(a.diagnostics.noise, "sigma2")
        reportDiff("THREADS run.noise.sigma2", a.diagnostics.noise.sigma2, b.diagnostics.noise.sigma2);
    end
    % repeat in the same session
    c = timeSeriesPreparation.run(arc, Reference = ref, Config = cfg, Bias = bb, Scale = ss);
    reportDiff("REPEAT run.arc.obs", a.arc.obs, c.arc.obs);
end

function reportDiff(label, x, y)
    if isequaln(x, y)
        fprintf("%s | bit-identical\n", label);
    else
        d = abs(double(x) - double(y));
        s = max(abs(double(x)), [], "all");
        fprintf("%s | max abs diff %.3e | rel to max %.3e\n", label, max(d, [], "all", "omitnan"), ...
            max(d, [], "all", "omitnan") / s);
    end
end

% ------------------------------------------------------------------ faults
function faults(root, mutFile)
    if ~isfile(mutFile), fprintf("FI no mutation file %s\n", mutFile); return; end
    muts = jsondecode(fileread(mutFile));
    work = fullfile(tempdir, "tspReviewFaults");
    if isfolder(work), rmdir(work, "s"); end
    mkdir(work);
    copyfile(fullfile(root, "+timeSeriesPreparation"), fullfile(work, "+timeSeriesPreparation"));
    copyfile(fullfile(root, "tests"), fullfile(work, "tests"));
    p0 = path;
    restoreP = onCleanup(@() path(p0)); %#ok<NASGU>
    rmpath(root); rmpath(fullfile(root, "tests"));
    addpath(work); addpath(fullfile(work, "tests"));
    fprintf("FI package resolves to %s\n", string(fileparts(which("timeSeriesPreparation.crnKernel"))));
    for k = 1:numel(muts)
        m = muts(k);
        f = fullfile(work, m.file);
        orig = fileread(f);
        n = count(orig, m.old);
        if n ~= 1
            fprintf("FI %s | not applied: old text found %d times\n", m.id, n);
            continue;
        end
        writeText(f, replace(orig, m.old, m.new));
        clear functions; rehash; %#ok<CLFUNC>
        detected = strings(0, 1); nrun = 0; nfail = 0; err = "";
        try
            tests = string(m.expectDetectedBy);
            if isempty(tests) || all(tests == "")
                tests = "ALL";
            end
            if any(tests == "ALL")
                s = matlab.unittest.TestSuite.fromFolder(fullfile(work, "tests"), "IncludingSubfolders", true);
                slow = arrayfun(@(x) any(ismember(x.Tags, ["speed" "extended" "realdata"])), s);
                s = s(~slow);
            else
                s = matlab.unittest.Test.empty;
                for j = 1:numel(tests)
                    tf = dir(fullfile(work, "tests", "**", tests(j) + ".m"));
                    if isempty(tf), fprintf("FI %s | test %s not found\n", m.id, tests(j)); continue; end
                    sj = matlab.unittest.TestSuite.fromFile(fullfile(tf(1).folder, tf(1).name));
                    excl = ["speed" "extended" "realdata"];
                    if isfield(m, "includeExtended") && m.includeExtended, excl = "realdata"; end
                    slow = arrayfun(@(x) any(ismember(x.Tags, excl)), sj);
                    s = [s, sj(~slow)]; %#ok<AGROW>
                end
            end
            runner = matlab.unittest.TestRunner.withNoPlugins;
            r = runner.run(s);
            nrun = numel(r); nfail = nnz([r.Failed]);
            detected = unique(string(extractBefore(string({r([r.Failed]).Name}), "/")));
        catch me
            err = me.identifier + ": " + me.message;
        end
        writeText(f, orig);
        clear functions; rehash; %#ok<CLFUNC>
        if err ~= ""
            fprintf("FI %s | %s | ERROR %s\n", m.id, m.category, err);
        else
            fprintf("FI %s | %s | %s | ran %d | failed %d | detected %d | by %s\n", m.id, m.category, ...
                m.file, nrun, nfail, nfail > 0, strjoin(detected, ","));
        end
    end
end

function writeText(f, s)
    fid = fopen(f, "w", "n", "UTF-8");
    assert(fid > 0, "cannot write " + f);
    c = onCleanup(@() fclose(fid));
    fwrite(fid, s, "char");
end

function restoreAll(p, d, r, th, w)
    path(p); cd(d); rng(r); maxNumCompThreads(th); warning(w);
end
