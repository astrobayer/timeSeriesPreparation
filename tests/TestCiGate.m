classdef TestCiGate < matlab.unittest.TestCase
%TESTCIGATE  The gate turns red on a failing test and on an empty suite.
%
%   DESCRIPTION
%     timeSeriesPreparationCiGate is the check every merge depends on, so its
%     two refusals are fault-injected like any other check: a planted failing
%     test and a folder without tests must each raise the gate's identifier,
%     and a planted passing test must not. The nested gate runs without
%     coverage and without the search database, into a temporary folder.
%
%   COVERAGE
%     contract    - a passing planted suite passes and writes junit.xml;
%                   Suite "unit", "speed", "realdata" and "all" each select
%                   exactly their planted tests (a test tagged realdata and
%                   extended is realdata); Suite "unit" runs with DATAPOOL
%                   unset, "realdata" sees it, and it is as before once
%                   the gate returns (2.0.1; DATAPOOL only since 2.0.2).
%                   A base class without test methods and a function file
%                   beside the tests are not reported as excluded (2.3.1).
%     robustness  - a failing planted test, an empty folder and a planted
%                   test class with a syntax error (excluded by MATLAB,
%                   2.2.1) are refused; with two excluded classes, one in a
%                   subfolder, the message names both (2.3.1).
%
%   ---------------------------------------------------------------------
%   timeSeriesPreparation v2.3.3 | 2026-12-05 14:00 (CET, UTC+01:00) | Matthias Weigelt with the help of Claude Code (Anthropic)

    methods (Test, TestTags = {'contract'})
        function passingSuitePasses(testCase)
            [tests, out] = plant(testCase, "TspGatePlantedPass", "verifyTrue(true)");
            r = timeSeriesPreparationCiGate(TestsFolder = tests, OutputDir = out, ...
                Coverage = false, SearchDatabase = false);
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
            r = timeSeriesPreparationCiGate(TestsFolder = tests, OutputDir = out, ...
                Coverage = false, SearchDatabase = false);
            testCase.verifyEqual(string({r.Name}), "TspGatePlantedPass/planted");
        end

        function suitesSelectTheirTiers(testCase)
            % One planted test per tier: Suite picks exactly its own (2.0.0).
            tests = testCase.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder;
            out = testCase.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder;
            tiers = ["Fast" "'contract'"; "Speed" "'speed'"; "Slow" "'reference','extended'"
                     "Real" "'reference','realdata'"; "RealSlow" "'reference','extended','realdata'"];
            for k = 1:size(tiers, 1)
                writeClass(tests, "TspTier" + tiers(k, 1), tiers(k, 2), "verifyTrue(true)");
            end
            want = struct("unit", "TspTierFast", "speed", ["TspTierSlow" "TspTierSpeed"], ...
                "realdata", ["TspTierReal" "TspTierRealSlow"], "all", sort("TspTier" + tiers(:, 1))');
            for suite = string(fieldnames(want))'
                r = timeSeriesPreparationCiGate(TestsFolder = tests, OutputDir = out, ...
                    Coverage = false, SearchDatabase = false, Suite = suite);
                testCase.verifyEqual(sort(extractBefore(string({r.Name}), "/")), want.(suite), suite);
            end
        end

        function unitTierHidesThePoolVariable(testCase)
            % A planted test records what it sees; the gate restores it.
            import matlab.unittest.fixtures.EnvironmentVariableFixture
            testCase.applyFixture(EnvironmentVariableFixture("DATAPOOL", "X:\env"));
            tests = testCase.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder;
            out = testCase.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder;
            seen = string(fullfile(out, "seen.txt"));
            record = "writelines(""|"" + string(getenv(""DATAPOOL"")), """ + seen + """)";
            writeClass(tests, "TspPoolSeenFast", "'contract'", "assertTrue(true); " + record);
            writeClass(tests, "TspPoolSeenReal", "'reference','realdata'", ...
                "assertTrue(true); " + record);
            want = struct("unit", "|", "realdata", "|X:\env");
            for suite = ["unit" "realdata"]
                timeSeriesPreparationCiGate(TestsFolder = tests, OutputDir = out, ...
                    Coverage = false, SearchDatabase = false, Suite = suite);
                testCase.verifyEqual(readlines(seen, "EmptyLineRule", "skip"), ...
                    want.(suite), suite);
                testCase.verifyEqual(string(getenv("DATAPOOL")), "X:\env", "restored after " + suite);
            end
        end
    end

    methods (Test, TestTags = {'robustness'})
        function failingTestIsRefused(testCase)
            [tests, out] = plant(testCase, "TspGatePlantedFail", "verifyFail('planted')");
            testCase.verifyError(@() timeSeriesPreparationCiGate(TestsFolder = tests, ...
                OutputDir = out, Coverage = false, SearchDatabase = false), ...
                "timeSeriesPreparation:timeSeriesPreparationCiGate:failed");
        end

        function excludedClassIsRefused(testCase)
            % A passing class beside one with an unbalanced block: MATLAB
            % excludes the second with a warning; the gate must not pass on
            % the first alone (run 47436128938).
            [tests, out] = plant(testCase, "TspGatePlantedPass", "verifyTrue(true)");
            writeBroken(tests, "TspGatePlantedBroken");
            testCase.verifyError(@() timeSeriesPreparationCiGate(TestsFolder = tests, ...
                OutputDir = out, Coverage = false, SearchDatabase = false), ...
                "timeSeriesPreparation:timeSeriesPreparationCiGate:excluded");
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
                timeSeriesPreparationCiGate(TestsFolder = tests, OutputDir = out, ...
                    Coverage = false, SearchDatabase = false);
                testCase.verifyFail("The gate passed with two excluded classes.");
            catch err
                testCase.verifyEqual(string(err.identifier), ...
                    "timeSeriesPreparation:timeSeriesPreparationCiGate:excluded");
                testCase.verifySubstring(err.message, "TspGateBrokenA.m");
                testCase.verifySubstring(err.message, "TspGateBrokenB.m");
                testCase.verifySubstring(err.message, "excluded 2 test file(s)");
            end
        end

        function emptyFolderIsRefused(testCase)
            fx = matlab.unittest.fixtures.TemporaryFolderFixture;
            tests = testCase.applyFixture(fx).Folder;
            out = testCase.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder;
            testCase.verifyError(@() timeSeriesPreparationCiGate(TestsFolder = tests, ...
                OutputDir = out, Coverage = false, SearchDatabase = false), ...
                "timeSeriesPreparation:timeSeriesPreparationCiGate:empty");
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
