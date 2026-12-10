function results = timeSeriesPreparationCiGate(options)
%TIMESERIESPREPARATIONCIGATE  The MATLAB gate: run every suite, report per tag, fail loudly.
%
%   SYNTAX
%     matlab -batch timeSeriesPreparationCiGate
%     results = timeSeriesPreparationCiGate(Name = Value)
%
%   DESCRIPTION
%     The gate command of GUIDE section 2. It
%       1. puts the toolbox on the path for this session only (Save = false:
%          the gate never writes pathdef.m and downloads nothing), with
%          gracefoReading from deps/gracefoReading and the test-only lsqvce
%          from deps/lsqvce when CI provides those checkouts;
%       2. collects every test class in tests/ and its subfolders, and
%          refuses before any test runs if MATLAB excluded one of them;
%       3. keeps the tests of the chosen Suite (see OPTIONS);
%       4. runs them, writes JUnit XML and Cobertura coverage of the package
%          to artifacts/, and prints passed + failed + incomplete = total,
%          overall and per test tag, for comparison with the prediction in
%          the PR body (GUIDE step 6);
%       5. raises an error if a test failed, so "matlab -batch" exits
%          non-zero and the CI job turns red.
%
%     Excluded classes. TestSuite.fromFolder only warns when it cannot load
%     a test file (a syntax error, a class that does not load), and the run
%     then looks complete without that class. The gate therefore compares
%     the files with the suite: every classdef file below the tests folder
%     that has a "methods (Test" block must appear in the suite by its class
%     name. Classes without test methods (shared base classes) and function
%     files are not checked. The check reads the files, not MATLAB's
%     warnings, so it finds every excluded file, also when other warnings
%     follow (2.3.1).
%
%     Pool. The fast tier never reads the data pool (plan D5), so for Suite
%     "unit" the gate unsets the environment variable DATAPOOL for its run
%     and restores it afterwards. A fast test that reached for the pool
%     through the variable is then incomplete, not quietly green. The
%     realdata tier reads the pool's Level-1A/1B days (docs/DATA_POOL.md
%     sections 2 and 3) through gracefoReading.poolFiles, which needs
%     gracefoReading 2.2.0 or later; with an older one those tests are
%     incomplete. Their extractions go to <pool>/cache/gracefoReading/,
%     never into a product folder.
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
%       timeSeriesPreparation:timeSeriesPreparationCiGate:excluded - a test
%           class in the tests folder is missing from the suite (MATLAB
%           excluded it); the message lists every such file.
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
%     variable DATAPOOL only: the preference astrobayer/dataPool stays
%     readable, because hiding it would mean writing the user's
%     matlabprefs.mat. An abstract class with test methods would be reported
%     as excluded; the tests folder has none.
%
%   REFERENCES
%     docs/GUIDE.md sections 1 and 2; docs/CONCEPT.md section 9.
%
%   See also setupTimeSeriesPreparation, runtests, matlab.unittest.TestRunner.
%
%   ---------------------------------------------------------------------
%   timeSeriesPreparation v2.3.3 | 2026-12-05 14:00 (CET, UTC+01:00) | Matthias Weigelt with the help of Claude Code (Anthropic)

    arguments
        options.TestsFolder (1,1) string = ""
        options.OutputDir (1,1) string = ""
        options.Coverage (1,1) logical = true
        options.SearchDatabase (1,1) logical = true
        options.Suite (1,1) string ...
            {mustBeMember(options.Suite, ["unit" "realdata" "speed" "all"])} = "unit"
    end

    import matlab.unittest.TestRunner
    import matlab.unittest.TestSuite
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

    suite = TestSuite.fromFolder(char(testsFolder), "IncludingSubfolders", true);
    missing = excludedFiles(testsFolder, suite);
    if ~isempty(missing)
        error("timeSeriesPreparation:timeSeriesPreparationCiGate:excluded", ...
            "MATLAB excluded %d test file(s) from the suite: %s", ...
            numel(missing), strjoin(missing, ", "));
    end
    % The pull-request gate runs the fast tier; the full-data tests
    % ('realdata') and benchmarks and slow studies ('speed', 'extended') run
    % when started by hand. A test with both kinds of tag is realdata.
    isRealdata = arrayfun(@(s) any(ismember(s.Tags, "realdata")), suite);
    isSlow = arrayfun(@(s) any(ismember(s.Tags, ["speed" "extended"])), suite) & ~isRealdata;
    switch options.Suite
        case "unit",     suite = suite(~isSlow & ~isRealdata);
        case "realdata", suite = suite(isRealdata);
        case "speed",    suite = suite(isSlow);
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
        % MATLAB's run: this file imports no package, so the package's run
        % is reachable only as timeSeriesPreparation.run.
        run(script);
        fprintf("search database built by %s\n", script);
    end

    nFailed = nnz([results.Failed]);
    if nFailed > 0
        error("timeSeriesPreparation:timeSeriesPreparationCiGate:failed", ...
            "%d of %d tests failed.", nFailed, numel(results));
    end
end

function missing = excludedFiles(folder, suite)
% Test class files below FOLDER (classdef with a "methods (Test" block) whose
% class is not in SUITE, as full paths.
    inSuite = extractBefore(string({suite.Name}), "/");
    inSuite = regexprep(inSuite, "^.*\.", "");   % pkg.Class -> Class
    missing = strings(1, 0);
    files = dir(fullfile(folder, "**", "*.m"));
    for k = 1:numel(files)
        file = fullfile(files(k).folder, files(k).name);
        src = fileread(file);
        isTestClass = ~isempty(regexp(src, "^\s*classdef\>", "once", "lineanchors")) && ...
            ~isempty(regexp(src, "^\s*methods\s*\(\s*Test\s*[,)]", "once", "lineanchors"));
        [~, name] = fileparts(files(k).name);
        if isTestClass && ~any(inSuite == name)
            missing(end+1) = string(file); %#ok<AGROW>
        end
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
