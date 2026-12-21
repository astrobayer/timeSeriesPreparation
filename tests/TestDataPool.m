classdef TestDataPool < matlab.unittest.TestCase
%TESTDATAPOOL  timeSeriesPreparation.internal.dataPool: the argument, else DATAPOOL, nothing else.
%
%   DESCRIPTION
%     docs/DATA_POOL.md section 1 as of 3.0.0: the DataPool argument
%     decides, else the environment variable DATAPOOL; with neither, an
%     error with an identifier. The preference astrobayer/dataPool is
%     neither read nor written, READING_DATA_POOL is not read, and the root
%     must be an absolute path to an existing folder. Each test sets the
%     environment with EnvironmentVariableFixture; the class checks at
%     teardown that matlabprefs.mat is unchanged. A source check holds that
%     no other package file reads the environment or a preference.
%
%   COVERAGE
%     contract    - the argument wins over DATAPOOL; DATAPOOL decides
%                   without it, and source names the winner; the user's
%                   real preference is not read; dataPool is the only
%                   package file that reads the environment, and no package
%                   file reads or writes a preference.
%     robustness  - READING_DATA_POOL alone, and no setting at all, are
%                   timeSeriesPreparation:dataPool:notSet; a relative root
%                   is timeSeriesPreparation:path:notAbsolute and a missing
%                   one timeSeriesPreparation:dataPool:noSuchFolder.
%     reference, precision, metamorphic, vectorisation, speed - exempt:
%                   the function computes no number.
%
%   ---------------------------------------------------------------------
%   timeSeriesPreparation v4.1.0 | 2026-12-11 21:00 (CET, UTC+01:00) | Matthias Weigelt with the help of Claude Opus 5.5 (Anthropic)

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
        function argumentWinsOverTheVariable(testCase)
            import matlab.unittest.fixtures.EnvironmentVariableFixture
            [a, b] = twoFolders(testCase);
            testCase.applyFixture(EnvironmentVariableFixture("DATAPOOL", b));
            [pool, source] = timeSeriesPreparation.internal.dataPool(DataPool = a);
            testCase.verifyEqual([pool source], [a "argument"]);
        end

        function variableDecidesWithoutArgument(testCase)
            import matlab.unittest.fixtures.EnvironmentVariableFixture
            [~, b] = twoFolders(testCase);
            testCase.applyFixture(EnvironmentVariableFixture("DATAPOOL", b));
            [pool, source] = timeSeriesPreparation.internal.dataPool();
            testCase.verifyEqual([pool source], [b "DATAPOOL"]);
        end

        function preferenceIsNotRead(testCase)
            % Whatever the user's preference holds, it is not the answer.
            testCase.verifyError(@() timeSeriesPreparation.internal.dataPool(), ...
                "timeSeriesPreparation:dataPool:notSet");
        end

        function onlyReaderOfTheEnvironment(testCase)
            % 3.0.0: one package file reads DATAPOOL; none reads or writes a
            % preference.
            root = fileparts(fileparts(mfilename("fullpath")));
            files = dir(fullfile(root, "+timeSeriesPreparation", "**", "*.m"));
            readers = strings(1, 0);
            prefs = strings(1, 0);
            for k = 1:numel(files)
                code = string(splitlines(fileread(fullfile(files(k).folder, files(k).name))));
                code = code(~startsWith(strtrim(code), "%"));
                if any(contains(code, "getenv("))
                    readers(end+1) = files(k).name; %#ok<AGROW>
                end
                if any(contains(code, ["getpref(" "setpref(" "ispref(" "addpref("]))
                    prefs(end+1) = files(k).name; %#ok<AGROW>
                end
            end
            testCase.verifyEqual(readers, "dataPool.m");
            testCase.verifyEmpty(prefs);
        end
    end

    methods (Test, TestTags = {'robustness'})
        function oldVariableIsNotRead(testCase)
            import matlab.unittest.fixtures.EnvironmentVariableFixture
            testCase.applyFixture(EnvironmentVariableFixture("READING_DATA_POOL", string(tempdir)));
            testCase.verifyError(@() timeSeriesPreparation.internal.dataPool(), ...
                "timeSeriesPreparation:dataPool:notSet");
        end

        function nothingSetIsAnError(testCase)
            testCase.verifyError(@() timeSeriesPreparation.internal.dataPool(), ...
                "timeSeriesPreparation:dataPool:notSet");
        end

        function relativeRootIsRefused(testCase)
            import matlab.unittest.fixtures.EnvironmentVariableFixture
            testCase.verifyError(@() timeSeriesPreparation.internal.dataPool(DataPool = "pool"), ...
                "timeSeriesPreparation:path:notAbsolute");
            testCase.applyFixture(EnvironmentVariableFixture("DATAPOOL", "pool"));
            testCase.verifyError(@() timeSeriesPreparation.internal.dataPool(), ...
                "timeSeriesPreparation:path:notAbsolute");
        end

        function missingRootIsRefused(testCase)
            testCase.verifyError(@() timeSeriesPreparation.internal.dataPool( ...
                DataPool = string(tempname)), "timeSeriesPreparation:dataPool:noSuchFolder");
        end
    end
end

function [a, b] = twoFolders(testCase)
% Two existing, distinct temporary folders.
    a = string(testCase.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder);
    b = string(testCase.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture).Folder);
end
