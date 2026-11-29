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
%                   and READING_DATA_POOL unset, "realdata" sees them, and
%                   both are as before once the gate returns (2.0.1).
%     robustness  - a failing planted test and an empty folder are refused.
%
%   ---------------------------------------------------------------------
%   timeSeriesPreparation v2.0.0 | 2026-11-29 14:30 (CET, UTC+01:00) | Matthias Weigelt with the help of Claude Code (Anthropic)

    methods (Test, TestTags = {'contract'})
        function passingSuitePasses(testCase)
            [tests, out] = plant(testCase, "TspGatePlantedPass", "verifyTrue(true)");
            r = timeSeriesPreparationCiGate(TestsFolder = tests, OutputDir = out, ...
                Coverage = false, SearchDatabase = false);
            testCase.verifyNumElements(r, 1);
            testCase.verifyTrue(all([r.Passed]));
            testCase.verifyTrue(isfile(fullfile(out, "junit.xml")));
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

        function unitTierHidesThePoolVariables(testCase)
            % A planted test records what it sees; the gate restores both.
            import matlab.unittest.fixtures.EnvironmentVariableFixture
            testCase.applyFixture(EnvironmentVariableFixture("DATAPOOL", "X:\env"));
            testCase.applyFixture(EnvironmentVariableFixture("READING_DATA_POOL", "X:\old"));
            tests = testCase.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder;
            out = testCase.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder;
            seen = string(fullfile(out, "seen.txt"));
            record = "writelines(string(getenv(""DATAPOOL"")) + ""|"" + " + ...
                "string(getenv(""READING_DATA_POOL"")), """ + seen + """)";
            writeClass(tests, "TspPoolSeenFast", "'contract'", "assertTrue(true); " + record);
            writeClass(tests, "TspPoolSeenReal", "'reference','realdata'", ...
                "assertTrue(true); " + record);
            want = struct("unit", "|", "realdata", "X:\env|X:\old");
            for suite = ["unit" "realdata"]
                timeSeriesPreparationCiGate(TestsFolder = tests, OutputDir = out, ...
                    Coverage = false, SearchDatabase = false, Suite = suite);
                testCase.verifyEqual(readlines(seen, "EmptyLineRule", "skip"), ...
                    want.(suite), suite);
                testCase.verifyEqual(string(getenv("DATAPOOL")) + "|" + ...
                    string(getenv("READING_DATA_POOL")), "X:\env|X:\old", "restored after " + suite);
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
