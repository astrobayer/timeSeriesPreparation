classdef TestDataPool < matlab.unittest.TestCase
%TESTDATAPOOL  timeSeriesPreparation.internal.dataPool resolves the pool in the convention's order.
%
%   DESCRIPTION
%     The data pool convention (docs/DATA_POOL.md section 1, owner
%     2026-11-28) orders the settings: the DataPool argument, the
%     environment variable DATAPOOL, the preference astrobayer/dataPool,
%     then, for one release and with a warning, READING_DATA_POOL; with
%     none, an error with an identifier. Each test sets the environment
%     with EnvironmentVariableFixture. The preference is never written
%     (2.0.1, plan section 4.9: tests never write matlabprefs.mat): the
%     tests of the order pass its value through the option Preference, and
%     one test reads the user's real preference without changing it. The
%     class checks at teardown that matlabprefs.mat is unchanged.
%
%   COVERAGE
%     contract    - each setting decides when every one before it is unset,
%                   and source names it; a setting before it wins; without
%                   Preference the user's real preference is what is read.
%     robustness  - READING_DATA_POOL alone gives the warning
%                   timeSeriesPreparation:dataPool:deprecatedVariable; no
%                   setting at all is the error timeSeriesPreparation:
%                   dataPool:notSet.
%     reference, precision, metamorphic, vectorisation, speed - exempt:
%                   the function computes no number.
%
%   ---------------------------------------------------------------------
%   timeSeriesPreparation v2.0.1 | 2026-11-29 14:30 (CET, UTC+01:00) | Matthias Weigelt with the help of Claude Code (Anthropic)

    properties (Access = private)
        Prefs   % dir() of matlabprefs.mat before the class, [] if absent
    end

    methods (TestClassSetup)
        function notePreferenceFile(testCase)
            testCase.Prefs = dir(fullfile(prefdir, "matlabprefs.mat"));
        end
    end

    methods (TestClassTeardown)
        function preferenceFileUnchanged(testCase)
            after = dir(fullfile(prefdir, "matlabprefs.mat"));
            testCase.verifyEqual(numel(after), numel(testCase.Prefs), ...
                "matlabprefs.mat appeared or vanished during TestDataPool.");
            if ~isempty(after) && ~isempty(testCase.Prefs)
                testCase.verifyEqual([after.datenum after.bytes], ...
                    [testCase.Prefs.datenum testCase.Prefs.bytes], ...
                    "TestDataPool wrote the user's matlabprefs.mat.");
            end
        end
    end

    methods (TestMethodSetup)
        function clearEveryVariable(testCase)
            import matlab.unittest.fixtures.EnvironmentVariableFixture
            testCase.applyFixture(EnvironmentVariableFixture("DATAPOOL", ""));
            testCase.applyFixture(EnvironmentVariableFixture("READING_DATA_POOL", ""));
        end
    end

    methods (Test, TestTags = {'contract'})
        function argumentWinsOverEverySetting(testCase)
            setEveryVariable(testCase);
            [pool, source] = timeSeriesPreparation.internal.dataPool( ...
                DataPool = "X:\arg", Preference = "X:\pref");
            testCase.verifyEqual([pool source], ["X:\arg" "argument"]);
        end

        function environmentWinsOverPreference(testCase)
            setEveryVariable(testCase);
            [pool, source] = timeSeriesPreparation.internal.dataPool(Preference = "X:\pref");
            testCase.verifyEqual([pool source], ["X:\env" "DATAPOOL"]);
        end

        function preferenceWinsOverOldVariable(testCase)
            import matlab.unittest.fixtures.EnvironmentVariableFixture
            setEveryVariable(testCase);
            testCase.applyFixture(EnvironmentVariableFixture("DATAPOOL", ""));
            [pool, source] = testCase.verifyWarningFree( ...
                @() timeSeriesPreparation.internal.dataPool(Preference = "X:\pref"));
            testCase.verifyEqual([pool source], ["X:\pref" "preference"]);
        end

        function realPreferenceIsReadWithoutStandIn(testCase)
            % Read only: whatever the user's preference holds is the answer.
            real = "";
            if ispref("astrobayer", "dataPool")
                real = string(getpref("astrobayer", "dataPool"));
            end
            if strlength(real) > 0
                [pool, source] = timeSeriesPreparation.internal.dataPool();
                testCase.verifyEqual([pool source], [real "preference"]);
            else
                testCase.verifyError(@() timeSeriesPreparation.internal.dataPool(), ...
                    "timeSeriesPreparation:dataPool:notSet");
            end
        end
    end

    methods (Test, TestTags = {'robustness'})
        function oldVariableWarns(testCase)
            import matlab.unittest.fixtures.EnvironmentVariableFixture
            testCase.applyFixture(EnvironmentVariableFixture("READING_DATA_POOL", "X:\old"));
            [pool, source] = testCase.verifyWarning( ...
                @() timeSeriesPreparation.internal.dataPool(Preference = ""), ...
                "timeSeriesPreparation:dataPool:deprecatedVariable");
            testCase.verifyEqual([pool source], ["X:\old" "READING_DATA_POOL"]);
        end

        function nothingSetIsAnError(testCase)
            testCase.verifyError(@() timeSeriesPreparation.internal.dataPool(Preference = ""), ...
                "timeSeriesPreparation:dataPool:notSet");
        end
    end
end

function setEveryVariable(testCase)
% Both variables, each with its own value, so the winner is visible.
    import matlab.unittest.fixtures.EnvironmentVariableFixture
    testCase.applyFixture(EnvironmentVariableFixture("DATAPOOL", "X:\env"));
    testCase.applyFixture(EnvironmentVariableFixture("READING_DATA_POOL", "X:\old"));
end
