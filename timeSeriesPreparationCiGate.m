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
%     TestData = false: a gate never downloads)
%     (and gracefoReading, when a checkout sits in deps/gracefoReading, as CI
%     provides it; lsqvce, a test-only dependency for the Q12 agreement test,
%     likewise from deps/lsqvce), runs every test class in tests/ and its subfolders, writes JUnit XML and
%     Cobertura coverage of the package to artifacts/, and prints the verdict
%     as passed + failed + incomplete = total, overall and per test tag, so the
%     measured run can be compared with the prediction in the PR body (GUIDE
%     step 6). A failed test raises an error, which makes "matlab -batch" exit
%     non-zero and the CI job red. An empty suite is refused: a gate that ran
%     nothing has not passed.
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
%     Suite           (1,1) string   ["unit"] Which tests run (2026-11-14):
%                                            "unit" every test WITHOUT the
%                                            tags 'speed' and 'extended' - the
%                                            pull-request gate; "extended"
%                                            only the tests WITH one of them
%                                            (benchmarks, one-time
%                                            verifications, slow studies) -
%                                            the CI workflow's manual
%                                            'extended' run; "all" both.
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
%
%   EXAMPLE
%     % Exactly what the CI job runs:
%     %   matlab -batch timeSeriesPreparationCiGate
%     % The benchmarks and one-time verifications, as the manual CI run does:
%     %   timeSeriesPreparationCiGate(Suite = "extended")
%     % A quick local run without coverage and search database:
%     %   results = timeSeriesPreparationCiGate(Coverage = false, SearchDatabase = false);
%
%   LIMITATIONS
%     An incomplete test (a failed assumption, e.g. gracefoReading absent)
%     does not fail the gate; it is counted and printed, and the PR body's
%     prediction is where it must have been expected.
%
%   REFERENCES
%     docs/GUIDE.md sections 1 and 2; docs/CONCEPT.md section 9.
%
%   See also setupTimeSeriesPreparation, runtests, matlab.unittest.TestRunner.
%
%   ---------------------------------------------------------------------
%   timeSeriesPreparation v1.7.0 | 2026-11-28 20:15 (CET, UTC+01:00) | Matthias Weigelt with the help of Claude Code (Anthropic)

    arguments
        options.TestsFolder (1,1) string = ""
        options.OutputDir (1,1) string = ""
        options.Coverage (1,1) logical = true
        options.SearchDatabase (1,1) logical = true
        options.Suite (1,1) string {mustBeMember(options.Suite, ["unit" "extended" "all"])} = "unit"
    end

    import matlab.unittest.TestRunner
    import matlab.unittest.TestSuite
    import matlab.unittest.plugins.XMLPlugin
    import matlab.unittest.plugins.CodeCoveragePlugin
    import matlab.unittest.plugins.codecoverage.CoberturaFormat

    root = string(fileparts(mfilename("fullpath")));
    deps = fullfile(root, "deps", "gracefoReading");
    if isfolder(fullfile(deps, "+gracefoReading"))
        setupTimeSeriesPreparation(GracefoReading = deps, Save = false, TestData = false);
    else
        setupTimeSeriesPreparation(Save = false, TestData = false);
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
    % The pull-request gate runs the unit tests; benchmarks ('speed') and
    % one-time verifications and slow studies ('extended') run on demand.
    slow = arrayfun(@(s) any(ismember(s.Tags, ["speed" "extended"])), suite);
    switch options.Suite
        case "unit",     suite = suite(~slow);
        case "extended", suite = suite(slow);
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

function printVerdict(label, r)
    fprintf("%-22s %d passed + %d failed + %d incomplete = %d\n", label, ...
        nnz([r.Passed]), nnz([r.Failed]), nnz([r.Incomplete]), numel(r));
end
