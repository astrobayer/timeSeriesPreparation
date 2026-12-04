function results = timeSeriesPreparationCiGate(options)
%TIMESERIESPREPARATIONCIGATE  The MATLAB gate: run every suite, report per tag, fail loudly.
%
%   SYNTAX
%     matlab -batch timeSeriesPreparationCiGate
%     results = timeSeriesPreparationCiGate(Name = Value)
%
%   DESCRIPTION
%     The gate command of GUIDE section 2. Puts the toolbox on the path for
%     this session only (Save = false: a gate never writes pathdef.m;
%     nothing is downloaded, by the gate or by any test, since 2.0.0)
%     (and gracefoReading, when a checkout sits in deps/gracefoReading, as CI
%     provides it; lsqvce, a test-only dependency for the Q12 agreement test,
%     likewise from deps/lsqvce), runs every test class in tests/ and its subfolders, writes JUnit XML and
%     Cobertura coverage of the package to artifacts/, and prints the verdict
%     as passed + failed + incomplete = total, overall and per test tag, so the
%     measured run can be compared with the prediction in the PR body (GUIDE
%     step 6). A failed test raises an error, which makes "matlab -batch" exit
%     non-zero and the CI job red. An empty suite is refused: a gate that ran
%     nothing has not passed. A test file that MATLAB excludes while building
%     the suite (a syntax error, a class that does not load) is refused
%     before any test runs (2.2.1): TestSuite.fromFolder only warns, and a
%     run without that class looked complete (run 47436128938: 687 tests
%     counted, 737 predicted). The fast tier never reads the pool (plan D5),
%     so for Suite "unit" the gate unsets the environment variable DATAPOOL
%     for its run and restores it afterwards (2.0.1; only DATAPOOL since
%     2.0.2, the one variable the toolbox reads): setup then reports the
%     pool from the preference astrobayer/dataPool or as not set, and a fast
%     test that reached for the pool through the variable would be
%     incomplete, not quietly green. The realdata tier reads the pool's
%     Level-1A/1B days from the archives as downloaded (docs/DATA_POOL.md
%     sections 2 and 3, 2.1.0) through gracefoReading.poolFiles, so it
%     needs gracefoReading 2.2.0 or later in deps/gracefoReading; with an
%     older one those tests are incomplete. Their extractions go to
%     <pool>/cache/gracefoReading/, never into a product folder.
%
%   INPUTS
%     (none)
%
%   OPTIONS
%     TestsFolder     (1,1) string   [""]    Folder of test classes; "" is
%                                            tests/ below the repository root.
%     OutputDir       (1,1) string   [""]    Folder for the reports; "" is
%                                            artifacts/ below the root.
%     Coverage        (1,1) logical  [true]  Collect statement coverage of
%                                            +timeSeriesPreparation.
%     SearchDatabase  (1,1) logical  [true]  Build the help search database
%                                            with html/buildSearchDatabase.m.
%     Suite           (1,1) string   ["unit"] Which tier runs (2.0.0, plan
%                                            D5): "unit", the fast tier, every
%                                            test WITHOUT the tags 'speed',
%                                            'extended' and 'realdata' - the
%                                            pull-request gate, committed data
%                                            only; "realdata" the tests tagged
%                                            'realdata', which read the full
%                                            data in the pool and are
%                                            incomplete without it; "speed"
%                                            the other tests tagged 'speed' or
%                                            'extended' (benchmarks, one-time
%                                            verifications, slow studies);
%                                            "all" every test. The last three
%                                            run only when started by hand
%                                            (the CI workflow's tier input).
%
%   OUTPUTS
%     results  (1,:) matlab.unittest.TestResult   -   One element per test,
%                                                     returned when no test
%                                                     failed.
%
%   ACCURACY
%     Not applicable, because the function computes no number. The counts it
%     prints are those of the TestResult array, unrounded.
%
%   ERRORS
%     Gate verdict:
%       timeSeriesPreparation:timeSeriesPreparationCiGate:failed - at least
%           one test failed.
%       timeSeriesPreparation:timeSeriesPreparationCiGate:empty - the tests
%           folder yields no test, or the chosen Suite selects none.
%       timeSeriesPreparation:timeSeriesPreparationCiGate:excluded - a file
%           in the tests folder was excluded from the suite; the message
%           names each file and MATLAB's reason.
%     Removed option value:
%       Suite = "extended" (before 2.0.0) is refused by the arguments block
%           with a MATLAB: identifier; it is Suite = "speed" now.
%
%   EXAMPLE
%     % Exactly what the CI job runs:
%     %   matlab -batch timeSeriesPreparationCiGate
%     % The benchmarks and slow studies, or the full-data tests, as the
%     % manual CI runs do:
%     %   timeSeriesPreparationCiGate(Suite = "speed")
%     %   timeSeriesPreparationCiGate(Suite = "realdata")
%     % A quick local run without coverage and search database:
%     %   results = timeSeriesPreparationCiGate(Coverage = false, SearchDatabase = false);
%
%   LIMITATIONS
%     An incomplete test (a failed assumption, e.g. gracefoReading absent)
%     does not fail the gate; it is counted and printed, and the PR body's
%     prediction is where it must have been expected. Suite "unit" hides the
%     pool variables only: the preference astrobayer/dataPool stays readable,
%     because hiding it would mean writing the user's matlabprefs.mat.
%
%   REFERENCES
%     docs/GUIDE.md sections 1 and 2; docs/CONCEPT.md section 9.
%
%   See also setupTimeSeriesPreparation, runtests, matlab.unittest.TestRunner.
%
%   ---------------------------------------------------------------------
%   timeSeriesPreparation v2.2.1 | 2026-12-01 12:00 (CET, UTC+01:00) | Matthias Weigelt with the help of Claude Code (Anthropic)

    arguments
        options.TestsFolder (1,1) string = ""
        options.OutputDir (1,1) string = ""
        options.Coverage (1,1) logical = true
        options.SearchDatabase (1,1) logical = true
        options.Suite (1,1) string {mustBeMember(options.Suite, ["unit" "realdata" "speed" "all"])} = "unit"
    end

    import matlab.unittest.TestRunner
    import matlab.unittest.plugins.XMLPlugin
    import matlab.unittest.plugins.CodeCoveragePlugin
    import matlab.unittest.plugins.codecoverage.CoberturaFormat

    root = string(fileparts(mfilename("fullpath")));
    if options.Suite == "unit"
        % The fast tier never reads the pool: hide its variable for this run.
        restore = hideVariable("DATAPOOL"); %#ok<NASGU> restored when the gate returns
    end
    deps = fullfile(root, "deps", "gracefoReading");
    if isfolder(fullfile(deps, "+gracefoReading"))
        setupTimeSeriesPreparation(GracefoReading = deps, Save = false);
    else
        setupTimeSeriesPreparation(Save = false);
    end
    % lsqvce is test-only (CONCEPT 10.1 X-07, Q12): on the path for the
    % agreement test, never through setupTimeSeriesPreparation.
    lsqvceDir = fullfile(root, "deps", "lsqvce");
    if isfolder(fullfile(lsqvceDir, "+lsqvce"))
        addpath(lsqvceDir);
        fprintf("lsqvce (test-only): %s\n", lsqvceDir);
    end
    fprintf("MATLAB %s\n", version);

    testsFolder = options.TestsFolder;
    if testsFolder == "", testsFolder = fullfile(root, "tests"); end
    outDir = options.OutputDir;
    if outDir == "", outDir = fullfile(root, "artifacts"); end
    if ~isfolder(outDir), mkdir(outDir); end

    % fromFolder excludes a file it cannot load with a warning only; the
    % warnings are captured and an exclusion refuses the gate (2.2.1).
    lastwarn("", "");
    suite = []; %#ok<NASGU> assigned by the evalc below
    report = evalc("suite = matlab.unittest.TestSuite.fromFolder(char(testsFolder), ""IncludingSubfolders"", true);");
    fprintf("%s", report);
    [~, warnId] = lastwarn;
    excluded = regexp(report, "[^""\n]*\.m(?="" was excluded)", "match");
    if ~isempty(excluded) || contains(warnId, "xclude", "IgnoreCase", true)
        error("timeSeriesPreparation:timeSeriesPreparationCiGate:excluded", ...
            "MATLAB excluded test file(s) from the suite (%s): %s", warnId, ...
            strjoin(string(excluded), ", "));
    end
    % The pull-request gate runs the fast tier; the full-data tests
    % ('realdata') and benchmarks and slow studies ('speed', 'extended') run
    % when started by hand. A test with both kinds of tag is realdata.
    real = arrayfun(@(s) any(ismember(s.Tags, "realdata")), suite);
    slow = arrayfun(@(s) any(ismember(s.Tags, ["speed" "extended"])), suite) & ~real;
    switch options.Suite
        case "unit",     suite = suite(~slow & ~real);
        case "realdata", suite = suite(real);
        case "speed",    suite = suite(slow);
    end
    fprintf("suite: %s (%d tests)\n", options.Suite, numel(suite));
    if isempty(suite)
        error("timeSeriesPreparation:timeSeriesPreparationCiGate:empty", ...
            "No test found in %s for Suite ""%s"".", testsFolder, options.Suite);
    end

    runner = TestRunner.withTextOutput;
    runner.addPlugin(XMLPlugin.producingJUnitFormat(char(fullfile(outDir, "junit.xml"))));
    if options.Coverage
        runner.addPlugin(CodeCoveragePlugin.forPackage("timeSeriesPreparation", ...
            "IncludingSubpackages", true, ...
            "Producing", CoberturaFormat(char(fullfile(outDir, "coverage.xml")))));
    end
    results = runner.run(suite);

    printVerdict("all tests", results);
    tags = unique([suite.Tags]);
    for k = 1:numel(tags)
        has = arrayfun(@(s) any(strcmp(s.Tags, tags{k})), suite);
        printVerdict("tag " + tags{k}, results(has));
    end

    if options.SearchDatabase
        script = fullfile(root, "html", "buildSearchDatabase.m");
        run(script);
        fprintf("search database built by %s\n", script);
    end

    nFailed = nnz([results.Failed]);
    if nFailed > 0
        error("timeSeriesPreparation:timeSeriesPreparationCiGate:failed", ...
            "%d of %d tests failed.", nFailed, numel(results));
    end
end

function restore = hideVariable(name)
% Unset environment variable NAME; the cleanup object restores what was there.
    had = isenv(name);
    value = getenv(name);
    unsetenv(name);
    restore = onCleanup(@() putBack(name, had, value));
end

function putBack(name, had, value)
    if had
        setenv(name, value);
    else
        unsetenv(name);
    end
end

function printVerdict(label, r)
    fprintf("%-22s %d passed + %d failed + %d incomplete = %d\n", label, ...
        nnz([r.Passed]), nnz([r.Failed]), nnz([r.Incomplete]), numel(r));
end
