classdef TestSetup < matlab.unittest.TestCase
%TESTSETUP  setupTimeSeriesPreparation's Save option (savepath), against a stub; removed options.
%
%   DESCRIPTION
%     Save (default true, toolboxInstaller's "Save path (savepath)" tick
%     box, owner 2026-11-28) writes the path with savepath after every
%     folder is added; a failing savepath is a warning, never an error.
%     The real savepath is NEVER called here: each test puts a stub
%     savepath.m in a temporary folder at the top of the path (PathFixture,
%     restored at teardown), and a FATAL assertion checks that
%     which("savepath") is that stub before setup runs, so the user's
%     pathdef.m cannot be written by this class. The stub counts its calls,
%     records the path it would have saved, and returns the status, or
%     raises the error, the test asks for (appdata of groot).
%
%   COVERAGE
%     contract    - Save defaults to true and calls savepath once, and
%                   info.saved is true; Save = false calls it never; the
%                   saved path holds the root, demos/ and the GracefoReading
%                   folder.
%     robustness  - a nonzero status and an error of savepath each give the
%                   warning timeSeriesPreparation:setupTimeSeriesPreparation:
%                   savepath, info.saved false, and the path still set;
%                   TestData, Sources and Downloader (removed in 2.0.0) each
%                   raise ...:removedOption before anything is saved.
%
%   ---------------------------------------------------------------------
%   timeSeriesPreparation v2.3.2 | 2026-11-29 13:00 (CET, UTC+01:00) | Matthias Weigelt with the help of Claude Code (Anthropic)

    properties (Constant)
        Key = "timeSeriesPreparationSavepathStub"
    end

    properties (Access = private)
        Root (1,1) string
    end

    methods (TestMethodSetup)
        function installStub(testCase)
            testCase.Root = string(fileparts(fileparts(mfilename("fullpath"))));
            folder = string(testCase.applyFixture( ...
                matlab.unittest.fixtures.TemporaryFolderFixture).Folder);
            stub = fullfile(folder, "savepath.m");
            writelines([ ...
                "function status = savepath(varargin)"
                "% Test stub (TestSetup): records the call, never writes pathdef.m."
                "    s = getappdata(groot, """ + testCase.Key + """);"
                "    s.calls = s.calls + 1;"
                "    s.path = string(path());"
                "    setappdata(groot, """ + testCase.Key + """, s);"
                "    if s.raise, error(""tsp:stub:savepath"", ""stub savepath failed""); end"
                "    status = s.status;"
                "end"], stub);
            testCase.applyFixture(matlab.unittest.fixtures.PathFixture(folder));
            rehash path;
            testCase.fatalAssertEqual(string(which("savepath")), stub, ...
                "The savepath stub does not shadow MATLAB's savepath; refusing to run setup.");
            setStub(testCase, 0, false);
            testCase.addTeardown(@() rmappdata(groot, testCase.Key));
        end
    end

    methods (Test, TestTags = {'contract'})
        function saveIsTheDefault(testCase)
            info = setupTimeSeriesPreparation(Verbose = false);
            s = getappdata(groot, testCase.Key);
            testCase.verifyEqual(s.calls, 1);
            testCase.verifyTrue(info.saved);
        end

        function saveFalseNeverCallsSavepath(testCase)
            info = setupTimeSeriesPreparation(Verbose = false, Save = false);
            s = getappdata(groot, testCase.Key);
            testCase.verifyEqual(s.calls, 0);
            testCase.verifyFalse(info.saved);
        end

        function savedPathHoldsEveryAddedFolder(testCase)
            reader = string(testCase.applyFixture( ...
                matlab.unittest.fixtures.TemporaryFolderFixture).Folder);
            mkdir(fullfile(reader, "+gracefoReading"));
            testCase.addTeardown(@() rmpath(reader));
            setupTimeSeriesPreparation(GracefoReading = reader, Verbose = false);
            s = getappdata(groot, testCase.Key);
            entries = split(s.path, pathsep);
            testCase.verifyEqual(s.calls, 1);
            for f = [testCase.Root, fullfile(testCase.Root, "demos"), reader]
                testCase.verifyTrue(any(strcmpi(entries, f)), ...
                    f + " is not on the path savepath was called with.");
            end
        end
    end

    methods (Test, TestTags = {'robustness'})
        function nonzeroStatusWarns(testCase)
            setStub(testCase, 1, false);
            info = testCase.verifyWarning( ...
                @() setupTimeSeriesPreparation(Verbose = false), ...
                "timeSeriesPreparation:setupTimeSeriesPreparation:savepath");
            testCase.verifyFalse(info.saved);
            testCase.verifyTrue(any(strcmpi(split(string(path()), pathsep), testCase.Root)));
        end

        function savepathErrorWarns(testCase)
            setStub(testCase, 0, true);
            info = testCase.verifyWarning( ...
                @() setupTimeSeriesPreparation(Verbose = false), ...
                "timeSeriesPreparation:setupTimeSeriesPreparation:savepath");
            testCase.verifyFalse(info.saved);
            s = getappdata(groot, testCase.Key);
            testCase.verifyEqual(s.calls, 1);
        end

        function removedOptionsRefuse(testCase)
            % 2.0.0: setup downloads nothing; its download options are errors.
            for name = ["TestData" "Sources" "Downloader"]
                testCase.verifyError(@() setupTimeSeriesPreparation(char(name), false, ...
                    "Verbose", false, "Save", false), ...
                    "timeSeriesPreparation:setupTimeSeriesPreparation:removedOption", name);
            end
            s = getappdata(groot, testCase.Key);
            testCase.verifyEqual(s.calls, 0, "A refused call saved the path.");
        end
    end
end

function setStub(testCase, status, raise)
    setappdata(groot, testCase.Key, struct("calls", 0, "path", "", ...
        "status", status, "raise", raise));
end
