classdef TestDataPool < matlab.unittest.TestCase
%TESTDATAPOOL  timeSeriesPreparation.internal.dataPool resolves the pool in the convention's order.
%
%   DESCRIPTION
%     The data pool convention (docs/DATA_POOL.md section 1, owner
%     2026-11-28) orders the settings: the DataPool argument, the
%     environment variable DATAPOOL, the preference astrobayer/dataPool,
%     then, for one release and with a warning, READING_DATA_POOL; with
%     none, an error with an identifier. Each test sets the environment
%     with EnvironmentVariableFixture and saves the user's preference
%     astrobayer/dataPool first, restoring it at teardown, so the user's
%     settings are unchanged after the class.
%
%   COVERAGE
%     contract    - each setting decides when every one before it is unset,
%                   and source names it; a setting before it wins.
%     robustness  - READING_DATA_POOL alone gives the warning
%                   timeSeriesPreparation:dataPool:deprecatedVariable; no
%                   setting at all is the error timeSeriesPreparation:
%                   dataPool:notSet.
%     reference, precision, metamorphic, vectorisation, speed - exempt:
%                   the function computes no number.
%
%   ---------------------------------------------------------------------
%   timeSeriesPreparation v1.7.0 | 2026-11-28 22:16 (CET, UTC+01:00) | Matthias Weigelt with the help of Claude Code (Anthropic)

    methods (TestMethodSetup)
        function clearEverySetting(testCase)
            import matlab.unittest.fixtures.EnvironmentVariableFixture
            had = ispref("astrobayer", "dataPool");
            value = [];
            if had
                value = getpref("astrobayer", "dataPool");
                rmpref("astrobayer", "dataPool");
            end
            testCase.addTeardown(@() restorePreference(had, value));
            testCase.applyFixture(EnvironmentVariableFixture("DATAPOOL", ""));
            testCase.applyFixture(EnvironmentVariableFixture("READING_DATA_POOL", ""));
        end
    end

    methods (Test, TestTags = {'contract'})
        function argumentWinsOverEverySetting(testCase)
            setEverything(testCase);
            [pool, source] = timeSeriesPreparation.internal.dataPool(DataPool = "X:\arg");
            testCase.verifyEqual([pool source], ["X:\arg" "argument"]);
        end

        function environmentWinsOverPreference(testCase)
            setEverything(testCase);
            [pool, source] = timeSeriesPreparation.internal.dataPool();
            testCase.verifyEqual([pool source], ["X:\env" "DATAPOOL"]);
        end

        function preferenceWinsOverOldVariable(testCase)
            import matlab.unittest.fixtures.EnvironmentVariableFixture
            setEverything(testCase);
            testCase.applyFixture(EnvironmentVariableFixture("DATAPOOL", ""));
            [pool, source] = testCase.verifyWarningFree( ...
                @() timeSeriesPreparation.internal.dataPool());
            testCase.verifyEqual([pool source], ["X:\pref" "preference"]);
        end
    end

    methods (Test, TestTags = {'robustness'})
        function oldVariableWarns(testCase)
            import matlab.unittest.fixtures.EnvironmentVariableFixture
            testCase.applyFixture(EnvironmentVariableFixture("READING_DATA_POOL", "X:\old"));
            [pool, source] = testCase.verifyWarning(@() timeSeriesPreparation.internal.dataPool(), ...
                "timeSeriesPreparation:dataPool:deprecatedVariable");
            testCase.verifyEqual([pool source], ["X:\old" "READING_DATA_POOL"]);
        end

        function nothingSetIsAnError(testCase)
            testCase.verifyError(@() timeSeriesPreparation.internal.dataPool(), ...
                "timeSeriesPreparation:dataPool:notSet");
        end
    end
end

function setEverything(testCase)
% Every setting, each with its own value, so the winner is visible.
    import matlab.unittest.fixtures.EnvironmentVariableFixture
    testCase.applyFixture(EnvironmentVariableFixture("DATAPOOL", "X:\env"));
    testCase.applyFixture(EnvironmentVariableFixture("READING_DATA_POOL", "X:\old"));
    setpref("astrobayer", "dataPool", 'X:\pref');
end

function restorePreference(had, value)
    if had
        setpref("astrobayer", "dataPool", value);
    elseif ispref("astrobayer", "dataPool")
        rmpref("astrobayer", "dataPool");
    end
end
