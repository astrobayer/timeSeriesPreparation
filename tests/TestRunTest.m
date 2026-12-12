classdef TestRunTest < matlab.unittest.TestCase
%TESTRUNTEST  The test entry point: tiers, pool, path, and red on a failing test or an empty suite.
%
%   DESCRIPTION
%     runTest_timeSeriesPreparation is the check every merge depends on, so
%     its refusals are fault-injected like any other check: a planted
%     failing test and a folder without tests must each raise its
%     identifier, and a planted passing test must not. The nested runs go
%     without coverage and without the search database, into temporary
%     folders.
%
%   COVERAGE
%     contract    - a passing planted suite passes and writes junit.xml;
%                   the fast tier selects exactly the planted tests without
%                   the tags speed, extended and realdata, the deep tier
%                   every planted test (3.0.0); the fast tier runs with
%                   DATAPOOL unset, the deep tier keeps it, and with
%                   DataPool sees that folder, and DATAPOOL is as before
%                   once the run returns; the MATLAB path is as before the
%                   run; DataPool with the fast tier, and a relative
%                   DataPool, TestsFolder or OutputDir, are refused before a
%                   test runs. A base class without test methods and a
%                   function file beside the tests are not reported as
%                   excluded (2.3.1).
%     robustness  - a failing planted test, an empty folder and a planted
%                   test class with a syntax error (excluded by MATLAB,
%                   2.2.1) are refused; with two excluded classes, one in a
%                   subfolder, the message names both (2.3.1).
%
%   ---------------------------------------------------------------------
%   timeSeriesPreparation v3.0.1 | 2026-12-11 21:00 (CET, UTC+01:00) | Matthias Weigelt with the help of Claude Opus 5.5 (Anthropic)

    methods (Test, TestTags = {'contract'})
        function passingSuitePasses(testCase)
            [tests, out] = plant(testCase, "TspGatePlantedPass", "verifyTrue(true)");
            r = runTest_timeSeriesPreparation("fast", TestsFolder = tests, OutputDir = out);
            testCase.verifyNumElements(r, 1);
            testCase.verifyTrue(all([r.Passed]));
            testCase.verifyTrue(isfile(fullfile(out, "junit.xml")));
        end

        function helperFilesAreNotExcluded(testCase)
            % A shared base class without test methods and a function file
            % are not test classes: the exclusion check leaves them alone.
            [tests, out] = plant(testCase, "TspGatePlantedPass", "verifyTrue(true)");
            writelines(["classdef TspGateBase < matlab.unittest.TestCase"
                        "    methods (TestMethodSetup)"
                        "        function setUp(~)"
                        "        end"
                        "    end"
                        "end"], fullfile(tests, "TspGateBase.m"));
            writelines(["function y = tspGateHelper(x)"; "    y = x;"; "end"], ...
                fullfile(tests, "tspGateHelper.m"));
            r = runTest_timeSeriesPreparation("fast", TestsFolder = tests, OutputDir = out);
            testCase.verifyEqual(string({r.Name}), "TspGatePlantedPass/planted");
        end

        function tiersSelectTheirTests(testCase)
            % One planted test per tag set: fast keeps the untagged-by-tier
            % one, deep keeps every one (3.0.0).
            tests = testCase.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder;
            out = testCase.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder;
            tiers = ["Fast" "'contract'"; "Speed" "'speed'"; "Slow" "'reference','extended'"
                     "Real" "'reference','realdata'"; "RealSlow" "'reference','extended','realdata'"];
            for k = 1:size(tiers, 1)
                writeClass(tests, "TspTier" + tiers(k, 1), tiers(k, 2), "verifyTrue(true)");
            end
            want = struct("fast", "TspTierFast", "deep", sort("TspTier" + tiers(:, 1))');
            for tier = ["fast" "deep"]
                r = runTest_timeSeriesPreparation(tier, TestsFolder = tests, OutputDir = out);
                testCase.verifyEqual(sort(extractBefore(string({r.Name}), "/")), want.(tier), tier);
            end
        end

        function poolVariablePerTier(testCase)
            % A planted test records what it sees; the run restores it.
            import matlab.unittest.fixtures.EnvironmentVariableFixture
            testCase.applyFixture(EnvironmentVariableFixture("DATAPOOL", "X:\env"));
            tests = testCase.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder;
            out = testCase.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder;
            pool = string(testCase.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder);
            seen = string(fullfile(out, "seen.txt"));
            record = "writelines(""|"" + string(getenv(""DATAPOOL"")), """ + seen + ...
                """, WriteMode = ""append"")";
            writeClass(tests, "TspPoolSeenReal", "'reference','realdata'", ...
                "assertTrue(true); " + record);
            writeClass(tests, "TspPoolSeenFast", "'contract'", "assertTrue(true); " + record);
            runTest_timeSeriesPreparation("fast", TestsFolder = tests, OutputDir = out);
            testCase.verifyEqual(readlines(seen, "EmptyLineRule", "skip"), "|", "fast");
            delete(seen);
            runTest_timeSeriesPreparation("deep", TestsFolder = tests, OutputDir = out);
            testCase.verifyEqual(readlines(seen, "EmptyLineRule", "skip"), ["|X:\env"; "|X:\env"], "deep");
            delete(seen);
            runTest_timeSeriesPreparation("deep", TestsFolder = tests, OutputDir = out, DataPool = pool);
            testCase.verifyEqual(readlines(seen, "EmptyLineRule", "skip"), ["|" + pool; "|" + pool], ...
                "deep with DataPool");
            testCase.verifyEqual(string(getenv("DATAPOOL")), "X:\env", "restored");
        end

        function pathIsRestored(testCase)
            % The run puts the toolbox on the path and takes it off again:
            % the path after it is the path before it.
            [tests, out] = plant(testCase, "TspGatePlantedPass", "verifyTrue(true)");
            before = path;
            runTest_timeSeriesPreparation("fast", TestsFolder = tests, OutputDir = out);
            testCase.verifyEqual(path, before);
        end

        function poolWithFastIsRefused(testCase)
            [tests, out] = plant(testCase, "TspGatePlantedPass", "verifyTrue(true)");
            testCase.verifyError(@() runTest_timeSeriesPreparation("fast", TestsFolder = tests, ...
                OutputDir = out, DataPool = string(tempdir)), ...
                "timeSeriesPreparation:runTest:poolWithFast");
        end

        function relativePathsAreRefused(testCase)
            % 3.0.0, docs/DATA_POOL.md section 1: nothing is resolved
            % against the current folder, and no test runs before.
            [tests, out] = plant(testCase, "TspGatePlantedPass", "verifyTrue(true)");
            id = "timeSeriesPreparation:path:notAbsolute";
            testCase.verifyError(@() runTest_timeSeriesPreparation("deep", TestsFolder = tests, ...
                OutputDir = out, DataPool = "pool"), id);
            testCase.verifyError(@() runTest_timeSeriesPreparation("fast", TestsFolder = "tests", ...
                OutputDir = out), id);
            testCase.verifyError(@() runTest_timeSeriesPreparation("fast", TestsFolder = tests, ...
                OutputDir = "artifacts"), id);
        end
    end

    methods (Test, TestTags = {'robustness'})
        function failingTestIsRefused(testCase)
            [tests, out] = plant(testCase, "TspGatePlantedFail", "verifyFail('planted')");
            testCase.verifyError(@() runTest_timeSeriesPreparation("fast", TestsFolder = tests, ...
                OutputDir = out), ...
                "timeSeriesPreparation:runTest:failed");
        end

        function excludedClassIsRefused(testCase)
            % A passing class beside one with an unbalanced block: MATLAB
            % excludes the second with a warning; the gate must not pass on
            % the first alone (run 47436128938).
            [tests, out] = plant(testCase, "TspGatePlantedPass", "verifyTrue(true)");
            writeBroken(tests, "TspGatePlantedBroken");
            testCase.verifyError(@() runTest_timeSeriesPreparation("fast", TestsFolder = tests, ...
                OutputDir = out), ...
                "timeSeriesPreparation:runTest:excluded");
        end

        function everyExcludedClassIsNamed(testCase)
            % Two broken classes: the gate names both, not only the one
            % behind MATLAB's last warning (suspect of the readability
            % review, 2.3.1), and in a subfolder too.
            [tests, out] = plant(testCase, "TspGatePlantedPass", "verifyTrue(true)");
            writeBroken(tests, "TspGateBrokenA");
            mkdir(fullfile(tests, "sub"));
            writeBroken(fullfile(tests, "sub"), "TspGateBrokenB");
            try
                runTest_timeSeriesPreparation("fast", TestsFolder = tests, OutputDir = out);
                testCase.verifyFail("The gate passed with two excluded classes.");
            catch err
                testCase.verifyEqual(string(err.identifier), ...
                    "timeSeriesPreparation:runTest:excluded");
                testCase.verifySubstring(err.message, "TspGateBrokenA.m");
                testCase.verifySubstring(err.message, "TspGateBrokenB.m");
                testCase.verifySubstring(err.message, "excluded 2 test file(s)");
            end
        end

        function emptyFolderIsRefused(testCase)
            fx = matlab.unittest.fixtures.TemporaryFolderFixture;
            tests = testCase.applyFixture(fx).Folder;
            out = testCase.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder;
            testCase.verifyError(@() runTest_timeSeriesPreparation("fast", TestsFolder = tests, ...
                OutputDir = out), ...
                "timeSeriesPreparation:runTest:empty");
        end
    end
end

function [tests, out] = plant(testCase, className, statement)
% A one-test class in its own temporary folder, and a second folder for reports.
    tests = testCase.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder;
    out = testCase.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder;
    src = ["classdef " + className + " < matlab.unittest.TestCase"
           "    methods (Test, TestTags = {'contract'})"
           "        function planted(testCase)"
           "            testCase." + statement + ";"
           "        end"
           "    end"
           "end"];
    writelines(src, fullfile(tests, className + ".m"));
end

function writeBroken(folder, className)
% A test class with an unbalanced block, which TestSuite.fromFolder excludes.
    src = ["classdef " + className + " < matlab.unittest.TestCase"
           "    methods (Test, TestTags = {'contract'})"
           "        function planted(testCase)"
           "            testCase.verifyTrue(true);"
           "        end"
           "    end"
           "        function stray(testCase)"
           "        end"
           "    end"
           "end"];
    writelines(src, fullfile(folder, className + ".m"));
end

function writeClass(folder, className, tags, statement)
% A one-test class with TAGS in FOLDER.
    src = ["classdef " + className + " < matlab.unittest.TestCase"
           "    methods (Test, TestTags = {" + tags + "})"
           "        function planted(testCase)"
           "            testCase." + statement + ";"
           "        end"
           "    end"
           "end"];
    writelines(src, fullfile(folder, className + ".m"));
end
