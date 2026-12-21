function results = runTest_timeSeriesPreparation(tier, options)
%RUNTEST_TIMESERIESPREPARATION  The one test entry point: run a tier, report per tag, fail loudly.
%   SYNTAX
%     runTest_timeSeriesPreparation()
%     results = runTest_timeSeriesPreparation(tier)
%     results = runTest_timeSeriesPreparation(tier, Name = Value)
%     matlab -batch "runTest_timeSeriesPreparation('fast', Coverage = true, Exit = true)"
%   DESCRIPTION
%     The test entry point of every astrobayer toolbox (3.0.0; it replaces
%     timeSeriesPreparationCiGate, and CI calls it). It
%       1. remembers the MATLAB path, puts the toolbox on it for this run
%          (setup_timeSeriesPreparation with Save = false: pathdef.m is
%          never written and nothing is downloaded), with gracefoReading
%          from deps/gracefoReading and the test-only lsqvce from deps/lsqvce
%          when CI provides those checkouts, and puts the path back at the
%          end, also after an error;
%       2. collects every test class in tests/ and its subfolders, and
%          refuses before any test runs if MATLAB excluded one of them;
%       3. keeps the tests of the TIER (see INPUTS);
%       4. runs them, writes JUnit XML (and, with Coverage, Cobertura
%          coverage of the package) to OutputDir, and prints passed + failed
%          + incomplete = total, overall and per test tag, for comparison
%          with the prediction in the PR body (GUIDE step 6);
%       5. raises an error if a test failed, or with Exit ends MATLAB with
%          status 1 (0 when none failed).
%     Excluded classes. TestSuite.fromFolder only warns when it cannot load
%     a test file, and the run then looks complete without that class. The
%     entry point therefore compares the files with the suite: every
%     classdef file below the tests folder that has a "methods (Test" block
%     must appear in the suite by its class name.
%     Pool. The fast tier never reads the data pool: the environment
%     variable DATAPOOL is unset for its run and put back afterwards, so a
%     fast test that reached for the pool is incomplete, not quietly green.
%     The deep tier hands DataPool to the tests as DATAPOOL for the run (and
%     puts the old value back); without DataPool it keeps whatever DATAPOOL
%     holds, and the realdata tests whose files are absent are incomplete,
%     never failed. They read the pool's Level-1A/1B days through
%     gracefoReading.poolFiles (gracefoReading 2.2.0 or later).
%   INPUTS
%     tier  (1,1) string   -   "fast" (default): every test WITHOUT the tags
%                              'speed', 'extended' and 'realdata' - the
%                              pull-request tier, committed data only;
%                              "deep": every test, the fast tier plus the
%                              full-data tests ('realdata') and the
%                              benchmarks and slow studies ('speed',
%                              'extended'). Given first when options follow.
%   OPTIONS
%     DataPool        (1,1) string   [""]    Absolute path of the data folder
%                                            for the deep tier; "" keeps
%                                            DATAPOOL as it is. Refused with
%                                            the fast tier.
%     TestsFolder     (1,1) string   [""]    Folder of test classes; "" is
%                                            tests/ below the repository root.
%     OutputDir       (1,1) string   [""]    Folder for the reports; "" is
%                                            artifacts/ below the root.
%     Coverage        (1,1) logical  [false] Collect statement coverage of
%                                            +timeSeriesPreparation (CI: true).
%     SearchDatabase  (1,1) logical  [false] Build the help search database
%                                            with html/buildSearchDatabase.m
%                                            after the run (CI: true).
%     Exit            (1,1) logical  [false] End MATLAB with status 0 or 1
%                                            instead of returning or raising,
%                                            for matlab -batch.
%     FileID          (1,1) double   [-1]    File identifier from fopen the
%                                            printed lines also go to; -1
%                                            none (ci-admin R8, logbook).
%     ShowOnScreen    (1,1) logical  [true]  Print the lines on screen.
%   OUTPUTS
%     results  (1,:) matlab.unittest.TestResult   -   One element per test,
%                                                     returned when no test
%                                                     failed.
%   ACCURACY
%     Not applicable, because the function computes no number. The counts it
%     prints are those of the TestResult array, unrounded.
%   ERRORS
%     Gate verdict:
%       timeSeriesPreparation:runTest:failed - at least one test failed.
%       timeSeriesPreparation:runTest:empty - the tests folder yields no
%           test, or the tier selects none.
%       timeSeriesPreparation:runTest:excluded - a test class in the tests
%           folder is missing from the suite (MATLAB excluded it); the
%           message lists every such file.
%     Input domain:
%       timeSeriesPreparation:runTest:poolWithFast - DataPool was given with
%           the fast tier, which reads no pool.
%       timeSeriesPreparation:path:notAbsolute - DataPool, TestsFolder or
%           OutputDir is not an absolute path.
%       timeSeriesPreparation:dataPool:noSuchFolder - DataPool is not an
%           existing folder (raised by internal.dataPool).
%     A tier other than "fast" and "deep" is refused by the arguments block
%     with a MATLAB: identifier (the Suite values of timeSeriesPreparationCiGate
%     are gone: "unit" is "fast", "all" is "deep").
%   EXAMPLE
%     % What a pull request runs, without coverage and search database:
%     %   results = runTest_timeSeriesPreparation();
%     % Everything, with the full data (by hand, or the CI dispatch input):
%     %   runTest_timeSeriesPreparation("deep", DataPool = "E:\DATAPOOL");
%   LIMITATIONS
%     An incomplete test (a failed assumption, e.g. gracefoReading absent)
%     does not fail the run; it is counted and printed, and the PR body's
%     prediction is where it must have been expected. An abstract class with
%     test methods would be reported as excluded; the tests folder has none.
%     The single tiers realdata and speed of the CI gate before 3.0.0 are not
%     offered: a test class can still be run alone with runtests.
%   REFERENCES
%     docs/GUIDE.md sections 1 and 2; docs/CONCEPT.md section 9;
%     docs/DATA_POOL.md section 5.
%   See also setup_timeSeriesPreparation, runtests, matlab.unittest.TestRunner.
%   ---------------------------------------------------------------------
%   timeSeriesPreparation v4.1.0 | 2026-12-11 21:00 (CET, UTC+01:00) | Matthias Weigelt with the help of Claude Opus 5.5 (Anthropic)

    arguments
        tier (1,1) string {mustBeMember(tier, ["fast" "deep"])} = "fast"
        options.DataPool (1,1) string = ""
        options.TestsFolder (1,1) string = ""
        options.OutputDir (1,1) string = ""
        options.Coverage (1,1) logical = false
        options.SearchDatabase (1,1) logical = false
        options.Exit (1,1) logical = false
        options.FileID (1,1) double {mustBeInteger} = -1
        options.ShowOnScreen (1,1) logical = true
    end
    say = @(varargin) timeSeriesPreparation.internal.logbook(sprintf(varargin{:}), ...
        options.FileID, options.ShowOnScreen);                 % R8

    if options.Exit
        try
            results = runTier(tier, options);
            exit(0);
        catch err
            say("%s\n", err.message);
            exit(1);
        end
    end
    results = runTier(tier, options);
end

function results = runTier(tier, options)
    say = @(varargin) timeSeriesPreparation.internal.logbook(sprintf(varargin{:}), ...
        options.FileID, options.ShowOnScreen);                 % R8
    import matlab.unittest.TestRunner
    import matlab.unittest.TestSuite
    import matlab.unittest.plugins.XMLPlugin
    import matlab.unittest.plugins.CodeCoveragePlugin
    import matlab.unittest.plugins.codecoverage.CoberturaFormat

    root = string(fileparts(mfilename("fullpath")));
    for name = ["TestsFolder" "OutputDir"]
        if options.(name) ~= ""
            timeSeriesPreparation.internal.requireAbsolutePath(options.(name), name);
        end
    end
    if tier == "fast"
        if options.DataPool ~= ""
            error("timeSeriesPreparation:runTest:poolWithFast", ...
                "The fast tier reads no data pool -> drop DataPool, or run the deep tier.");
        end
        % The fast tier never reads the pool: hide its variable for this run.
        restorePool = setVariable("DATAPOOL", ""); %#ok<NASGU> restored on return
    elseif options.DataPool ~= ""
        pool = timeSeriesPreparation.internal.dataPool(DataPool = options.DataPool);
        restorePool = setVariable("DATAPOOL", pool); %#ok<NASGU> restored on return
    end
    pathBefore = path;
    restorePath = onCleanup(@() path(pathBefore)); %#ok<NASGU> also after an error
    setup_timeSeriesPreparation(Save = false, Verbose = false);
    % gracefoReading (optional) and lsqvce (test-only, CONCEPT 10.1 X-07,
    % Q12) come from the checkouts CI makes in deps/, for this run only.
    for dep = ["gracefoReading" "lsqvce"]
        folder = fullfile(root, "deps", dep);
        if isfolder(fullfile(folder, "+" + dep))
            addpath(folder);
            say("%s (deps/): %s\n", dep, folder);
        end
    end
    say("MATLAB %s\n", version);

    testsFolder = options.TestsFolder;
    if testsFolder == "", testsFolder = fullfile(root, "tests"); end
    outDir = options.OutputDir;
    if outDir == "", outDir = fullfile(root, "artifacts"); end
    if ~isfolder(outDir), mkdir(outDir); end

    suite = TestSuite.fromFolder(char(testsFolder), "IncludingSubfolders", true);
    missing = excludedFiles(testsFolder, suite);
    if ~isempty(missing)
        error("timeSeriesPreparation:runTest:excluded", ...
            "MATLAB excluded %d test file(s) from the suite: %s", ...
            numel(missing), strjoin(missing, ", "));
    end
    % A pull request runs the fast tier; the deep tier adds the full-data
    % tests ('realdata') and the benchmarks and slow studies ('speed',
    % 'extended').
    if tier == "fast"
        isDeepOnly = arrayfun(@(s) any(ismember(s.Tags, ["realdata" "speed" "extended"])), suite);
        suite = suite(~isDeepOnly);
    end
    say("tier: %s (%d tests), DATAPOOL: ""%s""\n", tier, numel(suite), getenv("DATAPOOL"));
    if isempty(suite)
        error("timeSeriesPreparation:runTest:empty", ...
            "No test found in %s for the %s tier.", testsFolder, tier);
    end

    runner = TestRunner.withTextOutput;
    runner.addPlugin(XMLPlugin.producingJUnitFormat(char(fullfile(outDir, "junit.xml"))));
    if options.Coverage
        runner.addPlugin(CodeCoveragePlugin.forPackage("timeSeriesPreparation", ...
            "IncludingSubpackages", true, ...
            "Producing", CoberturaFormat(char(fullfile(outDir, "coverage.xml")))));
    end
    results = runner.run(suite);

    printVerdict("all tests", results, options);
    tags = unique([suite.Tags]);
    for k = 1:numel(tags)
        has = arrayfun(@(s) any(strcmp(s.Tags, tags{k})), suite);
        printVerdict("tag " + tags{k}, results(has), options);
    end

    if options.SearchDatabase
        script = fullfile(root, "html", "buildSearchDatabase.m");
        % MATLAB's run: this file imports no package, so the package's run
        % is reachable only as timeSeriesPreparation.run.
        run(script);
        say("search database built by %s\n", script);
    end

    nFailed = nnz([results.Failed]);
    if nFailed > 0
        error("timeSeriesPreparation:runTest:failed", ...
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

function restore = setVariable(name, value)
% Set environment variable NAME to VALUE ("" unsets it); the cleanup object
% restores what was there.
    had = isenv(name);
    before = getenv(name);
    if value == ""
        unsetenv(name);
    else
        setenv(name, value);
    end
    restore = onCleanup(@() putBack(name, had, before));
end

function putBack(name, had, value)
    if had
        setenv(name, value);
    else
        unsetenv(name);
    end
end

function printVerdict(label, r, options)
    say = @(varargin) timeSeriesPreparation.internal.logbook(sprintf(varargin{:}), ...
        options.FileID, options.ShowOnScreen);                 % R8
    say("%-22s %d passed + %d failed + %d incomplete = %d\n", label, ...
        nnz([r.Passed]), nnz([r.Failed]), nnz([r.Incomplete]), numel(r));
end
