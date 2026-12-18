classdef TestSetup < matlab.unittest.TestCase
%TESTSETUP  setup_timeSeriesPreparation: Save (savepath, against a stub), DataPool inspected only, removed options.
%
%   DESCRIPTION
%     Save (default true) writes the path with savepath after the toolbox
%     folders are added; a failing savepath is a warning, never an error.
%     The real savepath is NEVER called here: each test puts a stub
%     savepath.m in a temporary folder at the top of the path (PathFixture,
%     restored after the test) and fatally asserts that
%     which("savepath") is that stub before setup runs, so the user's
%     pathdef.m cannot be written by this suite. DataPool is inspected
%     only (3.0.0): never created, never stored; without it nothing is
%     looked up, DATAPOOL included.
%
%   COVERAGE
%     contract    - Save defaults to true and calls savepath once, and
%                   Save = false never calls it; the path savepath sees
%                   holds the root and examples/; a DataPool folder is
%                   inspected (every product missing in an empty one),
%                   nothing is created in it and no preference is written;
%                   without DataPool, DATAPOOL naming a folder that holds a
%                   product is not read.
%     robustness  - a nonzero status and an error of savepath each give the
%                   warning timeSeriesPreparation:setup:savepath, info.saved
%                   false, and the path still set; GracefoReading, TestData,
%                   Sources and Downloader raise ...:removedOption, and a
%                   relative or absent DataPool is refused, each before
%                   anything is saved.
%
%   ---------------------------------------------------------------------
%   timeSeriesPreparation v4.0.0 | 2026-12-11 21:00 (CET, UTC+01:00) | Matthias Weigelt with the help of Claude Opus 5.5 (Anthropic)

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
            info = setup_timeSeriesPreparation(Verbose = false);
            s = getappdata(groot, testCase.Key);
            testCase.verifyEqual(s.calls, 1);
            testCase.verifyTrue(info.saved);
        end

        function saveFalseNeverCallsSavepath(testCase)
            info = setup_timeSeriesPreparation(Verbose = false, Save = false);
            s = getappdata(groot, testCase.Key);
            testCase.verifyEqual(s.calls, 0);
            testCase.verifyFalse(info.saved);
        end

        function savedPathHoldsEveryAddedFolder(testCase)
            setup_timeSeriesPreparation(Verbose = false);
            s = getappdata(groot, testCase.Key);
            entries = split(s.path, pathsep);
            testCase.verifyEqual(s.calls, 1);
            for f = [testCase.Root, fullfile(testCase.Root, "examples")]
                testCase.verifyTrue(any(strcmpi(entries, f)), ...
                    f + " is not on the path savepath was called with.");
            end
        end

        function dataPoolIsInspectedNotStored(testCase)
            pool = string(testCase.applyFixture( ...
                matlab.unittest.fixtures.TemporaryFolderFixture).Folder);
            hadPref = ispref("astrobayer", "dataPool");
            info = setup_timeSeriesPreparation(Verbose = false, Save = false, DataPool = pool);
            testCase.verifyEqual(info.dataPool, pool);
            testCase.verifyFalse(any([info.data.present]), "An empty folder holds no product.");
            testCase.verifyEmpty(setdiff(string({dir(pool).name}), [".", ".."]), ...
                "setup created something in the folder it inspected.");
            testCase.verifyEqual(ispref("astrobayer", "dataPool"), hadPref, ...
                "setup wrote the preference astrobayer/dataPool.");
        end

        function omittedPoolLooksNothingUp(testCase)
            % DATAPOOL names a folder holding a catalogued product; without
            % DataPool the setup must not read it.
            import matlab.unittest.fixtures.EnvironmentVariableFixture
            pool = string(testCase.applyFixture( ...
                matlab.unittest.fixtures.TemporaryFolderFixture).Folder);
            row = timeSeriesPreparation.internal.dataCatalogue();
            row = row(1);
            folder = fullfile(pool, replace(row.fixed, "/", filesep));
            mkdir(folder);
            writelines("x", fullfile(folder, replace(row.glob, "*", "x")));
            testCase.applyFixture(EnvironmentVariableFixture("DATAPOOL", pool));
            withPool = setup_timeSeriesPreparation(Verbose = false, Save = false, DataPool = pool);
            testCase.assertTrue(withPool.data(1).present, "The planted product is not found.");
            info = setup_timeSeriesPreparation(Verbose = false, Save = false);
            testCase.verifyEqual(info.dataPool, "");
            testCase.verifyFalse(any([info.data.present]), "setup read DATAPOOL.");
        end
    end

    methods (Test, TestTags = {'robustness'})
        function nonzeroStatusWarns(testCase)
            setStub(testCase, 1, false);
            info = testCase.verifyWarning( ...
                @() setup_timeSeriesPreparation(Verbose = false), ...
                "timeSeriesPreparation:setup:savepath");
            testCase.verifyFalse(info.saved);
            testCase.verifyTrue(any(strcmpi(split(string(path()), pathsep), testCase.Root)));
        end

        function savepathErrorWarns(testCase)
            setStub(testCase, 0, true);
            info = testCase.verifyWarning( ...
                @() setup_timeSeriesPreparation(Verbose = false), ...
                "timeSeriesPreparation:setup:savepath");
            testCase.verifyFalse(info.saved);
            s = getappdata(groot, testCase.Key);
            testCase.verifyEqual(s.calls, 1);
        end

        function removedOptionsRefuse(testCase)
            % 2.0.0: setup downloads nothing; 3.0.0: it sets up no
            % dependency. Their options are errors.
            for name = ["GracefoReading" "TestData" "Sources" "Downloader"]
                testCase.verifyError(@() setup_timeSeriesPreparation(char(name), "x", ...
                    "Verbose", false), ...
                    "timeSeriesPreparation:setup:removedOption", name);
            end
            s = getappdata(groot, testCase.Key);
            testCase.verifyEqual(s.calls, 0, "A refused call saved the path.");
        end

        function badDataPoolRefusesBeforeSaving(testCase)
            testCase.verifyError(@() setup_timeSeriesPreparation(Verbose = false, ...
                DataPool = "pool"), "timeSeriesPreparation:path:notAbsolute");
            testCase.verifyError(@() setup_timeSeriesPreparation(Verbose = false, ...
                DataPool = string(tempname)), "timeSeriesPreparation:dataPool:noSuchFolder");
            s = getappdata(groot, testCase.Key);
            testCase.verifyEqual(s.calls, 0, "A refused call saved the path.");
        end
    end
end

function setStub(testCase, status, raise)
    setappdata(groot, testCase.Key, struct("calls", 0, "path", "", ...
        "status", status, "raise", raise));
end
