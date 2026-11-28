classdef TestSetupTestData < matlab.unittest.TestCase
%TESTSETUPTESTDATA  setupTimeSeriesPreparation's DataPool and TestData options, against a stub.
%
%   DESCRIPTION
%     TestData (default true, data pool convention section 5) downloads the
%     sources of a test-data list that are not in the pool, checks each
%     download's SHA-256, unpacks a day archive into its day folder and
%     stores a .gz as downloaded; DataPool saves the pool as the preference
%     astrobayer/dataPool. NOTHING IS DOWNLOADED here: every call goes
%     through callSetup, which passes a stub Downloader (it copies files the
%     test built, and counts its calls), a planted list in a temporary
%     folder (Sources), a temporary pool and Save = false, so neither the
%     network nor pathdef.m is touched. The pool reaches setup through the
%     environment (EnvironmentVariableFixture) rather than DataPool, which
%     would write the user's preference; the one test of the preference
%     saves it first and restores it at teardown.
%
%   COVERAGE
%     contract    - missing sources are downloaded and placed (archive
%                   unpacked whole into its day folder, .gz kept as
%                   downloaded) and reported; a second call downloads
%                   nothing; TestData = false never calls the downloader;
%                   DataPool is saved as the preference astrobayer/dataPool.
%     robustness  - a digest mismatch, a failing download, an archive
%                   without a listed file and a missing pool each give
%                   their warning and place nothing, and the other sources
%                   still go on.
%     reference, precision, metamorphic, vectorisation, speed - exempt:
%                   the setup computes no number.
%
%   ---------------------------------------------------------------------
%   timeSeriesPreparation v1.8.0 | 2026-11-28 22:16 (CET, UTC+01:00) | Matthias Weigelt with the help of Claude Code (Anthropic)

    properties (Constant)
        Key = "timeSeriesPreparationDownloaderStub"
        ArchiveUrl = "https://example.org/day/gracefo_1B_2020-01-02_RL04.ascii.noLRI.tgz"
        GzUrl = "https://example.org/itsg/GRACEFO-1_nonConservativeForces_2020-01-02.txt.gz"
        DayFolder = "GRACEFO/L1B/RL04/2020/2020-01-02"
        GzFile = "ITSG/operational/GRACEFO-1/nonConservativeForces/2020/" + ...
            "GRACEFO-1_nonConservativeForces_2020-01-02.txt.gz"
    end

    properties (Access = private)
        Pool (1,1) string
        Work (1,1) string
        Archive (1,1) string
        Gz (1,1) string
    end

    methods (TestMethodSetup)
        function plantServerAndPool(testCase)
            import matlab.unittest.fixtures.TemporaryFolderFixture
            import matlab.unittest.fixtures.EnvironmentVariableFixture
            testCase.Pool = string(testCase.applyFixture(TemporaryFolderFixture).Folder);
            testCase.Work = string(testCase.applyFixture(TemporaryFolderFixture).Folder);
            testCase.applyFixture(EnvironmentVariableFixture("DATAPOOL", testCase.Pool));
            % The "server": a day archive with a subfolder (as ISDC's) and a .gz.
            day = fullfile(testCase.Work, "content", "gracefo_1B_2020-01-02_RL04");
            mkdir(day);
            writelines("act c", fullfile(day, "ACT1B_2020-01-02_C_04.txt"));
            writelines("act d", fullfile(day, "ACT1B_2020-01-02_D_04.txt"));
            writelines("rpt", fullfile(day, "ACT1B_2020-01-02_C_04.rpt"));
            testCase.Archive = fullfile(testCase.Work, "day.tgz");
            tar(testCase.Archive, "gracefo_1B_2020-01-02_RL04", fullfile(testCase.Work, "content"));
            plain = fullfile(testCase.Work, "ncf.txt");
            writelines("ncf", plain);
            gzip(plain, fullfile(testCase.Work, "gz"));
            testCase.Gz = fullfile(testCase.Work, "gz", "ncf.txt.gz");
            setStub(testCase, strings(1, 0));
            testCase.addTeardown(@() rmappdata(groot, testCase.Key));
        end
    end

    methods (Test, TestTags = {'contract'})
        function missingSourcesAreDownloadedAndPlaced(testCase)
            info = callSetup(testCase, writeList(testCase));
            testCase.verifyEqual(info.testData.downloaded, ["day"; "ncf"]);
            testCase.verifyEmpty(info.testData.failed);
            testCase.verifyEqual(info.testData.MB, 3);
            testCase.verifyEqual(info.dataPool, testCase.Pool);
            day = fullfile(testCase.Pool, testCase.DayFolder);
            % The whole day lands in its day folder, flat; the archive is not kept.
            testCase.verifyTrue(isfile(fullfile(day, "ACT1B_2020-01-02_D_04.txt")));
            testCase.verifyTrue(isfile(fullfile(day, "ACT1B_2020-01-02_C_04.rpt")));
            testCase.verifyEqual(numel(dir(fullfile(day, "*.tgz"))), 0);
            % The .gz is stored as downloaded.
            gz = fullfile(testCase.Pool, testCase.GzFile);
            testCase.verifyEqual(timeSeriesPreparation.internal.fileSha256(gz), ...
                timeSeriesPreparation.internal.fileSha256(testCase.Gz));
            testCase.verifyEqual(stubCalls(testCase), 2);
        end

        function presentSourcesAreSkipped(testCase)
            list = writeList(testCase);
            callSetup(testCase, list);
            info = callSetup(testCase, list);
            testCase.verifyEqual(stubCalls(testCase), 2, "the second call downloaded again");
            testCase.verifyEmpty(info.testData.downloaded);
            testCase.verifyEqual(info.testData.present, ["day"; "ncf"]);
        end

        function testDataFalseNeverDownloads(testCase)
            info = callSetup(testCase, writeList(testCase), TestData = false);
            testCase.verifyEqual(stubCalls(testCase), 0);
            testCase.verifyEmpty(info.testData.downloaded);
            testCase.verifyEqual(info.dataPool, "");
        end

        function dataPoolIsSavedAsPreference(testCase)
            keepPreference(testCase);
            pool = fullfile(testCase.Pool, "chosen");
            info = callSetup(testCase, writeList(testCase), DataPool = pool, TestData = false);
            testCase.verifyEqual(string(getpref("astrobayer", "dataPool")), pool);
            testCase.verifyEqual(info.dataPool, pool);
        end
    end

    methods (Test, TestTags = {'robustness'})
        function digestMismatchPlacesNothing(testCase)
            list = writeList(testCase, DaySha = string(repmat('0', 1, 64)));
            info = testCase.verifyWarning(@() callSetup(testCase, list), ...
                "timeSeriesPreparation:setupTimeSeriesPreparation:testDataDigest");
            testCase.verifyEqual(info.testData.failed, "day");
            testCase.verifyEqual(info.testData.downloaded, "ncf");
            testCase.verifyFalse(isfolder(fullfile(testCase.Pool, testCase.DayFolder)) && ...
                ~isempty(dir(fullfile(testCase.Pool, testCase.DayFolder, "*.txt"))));
        end

        function failingDownloadGoesOn(testCase)
            setStub(testCase, testCase.ArchiveUrl);
            info = testCase.verifyWarning(@() callSetup(testCase, writeList(testCase)), ...
                "timeSeriesPreparation:setupTimeSeriesPreparation:testDataDownload");
            testCase.verifyEqual(info.testData.failed, "day");
            testCase.verifyEqual(info.testData.downloaded, "ncf");
        end

        function archiveWithoutListedFileWarns(testCase)
            list = writeList(testCase, Extra = "THR1B_2020-01-02_D_04.txt");
            info = testCase.verifyWarning(@() callSetup(testCase, list), ...
                "timeSeriesPreparation:setupTimeSeriesPreparation:testDataMissing");
            testCase.verifyEqual(info.testData.failed, "day");
        end

        function noPoolWarnsAndDownloadsNothing(testCase)
            import matlab.unittest.fixtures.EnvironmentVariableFixture
            keepPreference(testCase);
            if ispref("astrobayer", "dataPool")
                rmpref("astrobayer", "dataPool");
            end
            testCase.applyFixture(EnvironmentVariableFixture("DATAPOOL", ""));
            testCase.applyFixture(EnvironmentVariableFixture("READING_DATA_POOL", ""));
            info = testCase.verifyWarning(@() callSetup(testCase, writeList(testCase)), ...
                "timeSeriesPreparation:setupTimeSeriesPreparation:noDataPool");
            testCase.verifyEqual(stubCalls(testCase), 0);
            testCase.verifyEqual(info.dataPool, "");
        end
    end
end

function info = callSetup(testCase, list, varargin)
% The only way this class calls setup: stub downloader, planted list, no savepath.
    key = testCase.Key;
    info = setupTimeSeriesPreparation(varargin{:}, Verbose = false, Save = false, ...
        Sources = list, Downloader = @(file, url) stubDownload(key, file, url));
end

function list = writeList(testCase, options)
% A planted SOURCES.json: the day archive (2 listed files) and the .gz.
    arguments
        testCase
        options.DaySha (1,1) string = ""
        options.Extra (1,1) string = ""
    end
    daySha = options.DaySha;
    if daySha == ""
        daySha = timeSeriesPreparation.internal.fileSha256(testCase.Archive);
    end
    dayFiles = testCase.DayFolder + "/" + ["ACT1B_2020-01-02_C_04.txt" "ACT1B_2020-01-02_D_04.txt"];
    if options.Extra ~= ""
        dayFiles(end + 1) = testCase.DayFolder + "/" + options.Extra;
    end
    gzSha = char(timeSeriesPreparation.internal.fileSha256(testCase.Gz));
    sources = {struct("id", "day", "url", testCase.ArchiveUrl, "files", {cellstr(dayFiles)}, ...
                      "MB", 2, "sha256", char(daySha))
               struct("id", "ncf", "url", testCase.GzUrl, "files", {{char(testCase.GzFile)}}, ...
                      "MB", 1, "sha256", gzSha)};
    list = fullfile(testCase.Work, "SOURCES.json");
    writelines(jsonencode(struct("schema", 1, "sources", {sources})), list);
    setappdata(groot, testCase.Key + "Map", ...
        struct("urls", [testCase.ArchiveUrl testCase.GzUrl], ...
               "files", [testCase.Archive testCase.Gz]));
    testCase.addTeardown(@() rmappdataIfAny(testCase.Key + "Map"));
end

function stubDownload(key, file, url)
% The downloader stub: counts, fails for the URLs the test names, copies.
    s = getappdata(groot, key);
    s.calls = s.calls + 1;
    setappdata(groot, key, s);
    if any(s.fail == string(url))
        error("tsp:stub:download", "stub download of %s failed", url);
    end
    m = getappdata(groot, key + "Map");
    copyfile(m.files(m.urls == string(url)), file);
end

function setStub(testCase, fail)
    setappdata(groot, testCase.Key, struct("calls", 0, "fail", fail));
end

function n = stubCalls(testCase)
    s = getappdata(groot, testCase.Key);
    n = s.calls;
end

function keepPreference(testCase)
% Restore the user's astrobayer/dataPool at teardown, whatever the test did.
    had = ispref("astrobayer", "dataPool");
    value = [];
    if had
        value = getpref("astrobayer", "dataPool");
    end
    testCase.addTeardown(@() restorePreference(had, value));
end

function restorePreference(had, value)
    if had
        setpref("astrobayer", "dataPool", value);
    elseif ispref("astrobayer", "dataPool")
        rmpref("astrobayer", "dataPool");
    end
end

function rmappdataIfAny(name)
    if isappdata(groot, name)
        rmappdata(groot, name);
    end
end
