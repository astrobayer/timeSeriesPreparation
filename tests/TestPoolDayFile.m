classdef TestPoolDayFile < matlab.unittest.TestCase
%TESTPOOLDAYFILE  The realdata tests read Level-1B days from the archives as downloaded.
%
%   DESCRIPTION
%     Since 2.1.0 the pool holds the GRACE-FO and GRACE Level-1A/1B days as
%     downloaded (docs/DATA_POOL.md sections 2 and 3, revision of
%     2026-12-01): one archive per day and kind in a year folder, e.g.
%     GRACEFO/L1B/RL04/2020/gracefo_1B_2020-01-08_RL04.ascii.noLRI.tgz,
%     never an unpacked day folder. The realdata tests take their files
%     through tests/poolDayFile.m, which asks gracefoReading.poolFiles
%     (gracefoReading 2.2.0). This class builds such a pool in a temporary
%     folder, with archives made here by tar from two committed excerpts
%     (tests/data/excerpts, 2020-01-08: ACT1B C and KBR1B Y) inside a
%     folder of the archive's own, so the members are found by name at
%     any depth, and checks the path the realdata tests rely on without
%     the user's pool. Incomplete (never passed) when gracefoReading or
%     its poolFiles is not on the path.
%
%   COVERAGE
%     contract    - a member is found, lies in the pool's cache (never in
%                   the product folder), is byte-identical to the file that
%                   went into the archive and reads as that file reads; the
%                   extraction is reused while the archive is unchanged and
%                   renewed when the archive changes.
%     robustness  - an archive that cannot be opened raises
%                   gracefoReading:poolFiles:unreadableArchive naming it (a
%                   failure, not an incomplete test); a day without
%                   an archive is gracefoReading:poolFiles:missingArchive
%                   (the old id gracefoReading:poolFiles:Missing is still
%                   accepted for gracefoReading < 3.0.0), also when an
%                   unpacked day folder of the old layout holds the file
%                   (no fallback).
%     precision, reference, speed, vectorisation, metamorphic - exempt: a
%                   file lookup, no number.
%
%   ---------------------------------------------------------------------
%   timeSeriesPreparation v4.0.0 | 2026-12-04 12:00 (CET, UTC+01:00) | Matthias Weigelt with the help of Claude Code (Anthropic)

    properties
        Pool string
    end

    methods (TestMethodSetup)
        function plantPool(testCase)
            testCase.assumeNotEmpty(meta.package.fromName("gracefoReading"), ...
                "gracefoReading is not on the path.");
            testCase.assumeNotEmpty(which("gracefoReading.poolFiles"), ...
                "gracefoReading has no poolFiles (needs 2.2.0 or later).");
            testCase.Pool = string(testCase.applyFixture( ...
                matlab.unittest.fixtures.TemporaryFolderFixture).Folder);
            plantArchive(testCase, ["ACT1B_2020-01-08_C_04.txt" "KBR1B_2020-01-08_Y_04.txt"]);
        end
    end

    methods (Test, TestTags = {'contract'})
        function memberIsFoundAndRead(testCase)
            f = poolDayFile(testCase, "GRACEFO-L1B", "2020-01-08", "ACT1B_2020-01-08_C_*.txt", ...
                "TestPoolDayFile", DataPool = testCase.Pool);
            [~, name, ext] = fileparts(f);
            testCase.verifyEqual(name + ext, "ACT1B_2020-01-08_C_04.txt");
            testCase.verifyFalse(startsWith(f, yearFolder(testCase)), ...
                "The member was extracted into the product folder.");
            src = excerpt("ACT1B_2020-01-08_C_04.txt");
            testCase.verifyEqual(timeSeriesPreparation.internal.fileSha256(f), ...
                timeSeriesPreparation.internal.fileSha256(src));
            [t1, o1] = gracefoReading.readL1b(f, "TimeFormat", "gpsns");
            [t0, o0] = gracefoReading.readL1b(src, "TimeFormat", "gpsns");
            testCase.verifyEqual(t1, t0);
            testCase.verifyEqual(o1, o0);
        end

        function extractionIsReusedUntilTheArchiveChanges(testCase)
            act = excerpt("ACT1B_2020-01-08_C_04.txt");
            kbr = excerpt("KBR1B_2020-01-08_Y_04.txt");
            f = poolDayFile(testCase, "GRACEFO-L1B", "2020-01-08", "ACT1B_2020-01-08_C_*.txt", ...
                "TestPoolDayFile", DataPool = testCase.Pool);
            % Probe: change the extracted copy. A reused extraction keeps
            % the change; a new one restores the member.
            copyfile(kbr, f, "f");
            g = poolDayFile(testCase, "GRACEFO-L1B", "2020-01-08", "ACT1B_2020-01-08_C_*.txt", ...
                "TestPoolDayFile", DataPool = testCase.Pool);
            testCase.verifyEqual(timeSeriesPreparation.internal.fileSha256(g), ...
                timeSeriesPreparation.internal.fileSha256(kbr), "The extraction was not reused.");
            % A new download of the day (other bytes) is extracted again.
            plantArchive(testCase, "ACT1B_2020-01-08_C_04.txt");
            h = poolDayFile(testCase, "GRACEFO-L1B", "2020-01-08", "ACT1B_2020-01-08_C_*.txt", ...
                "TestPoolDayFile", DataPool = testCase.Pool);
            testCase.verifyEqual(timeSeriesPreparation.internal.fileSha256(h), ...
                timeSeriesPreparation.internal.fileSha256(act), "The changed archive was not extracted again.");
        end
    end

    methods (Test, TestTags = {'robustness'})
        function corruptArchiveRaises(testCase)
            bad = fullfile(yearFolder(testCase), "gracefo_1B_2020-01-09_RL04.ascii.noLRI.tgz");
            fid = fopen(bad, "w");
            fwrite(fid, uint8('this is not a gzip-compressed tar archive'));
            fclose(fid);
            raised = [];
            try
                poolDayFile(testCase, "GRACEFO-L1B", "2020-01-09", "KBR1B_2020-01-09_Y_*.txt", ...
                    "TestPoolDayFile", DataPool = testCase.Pool);
            catch err
                raised = err;
            end
            testCase.assertNotEmpty(raised, "A corrupt archive was read without an error.");
            testCase.verifyFalse(isa(raised, "matlab.unittest.qualifications.exceptions.AssumptionFailedException"), ...
                "A corrupt archive made the test incomplete instead of failing it.");
            testCase.verifyEqual(string(raised.identifier), "gracefoReading:poolFiles:unreadableArchive");
            testCase.verifyTrue(contains(string(raised.message), "gracefo_1B_2020-01-09_RL04.ascii.noLRI.tgz"), ...
                "The message does not name the archive: " + raised.message);
        end

        function dayWithoutArchiveIsMissing(testCase)
            verifyMissing(testCase, @() gracefoReading.poolFiles("GRACEFO-L1B", "2020-01-10", ...
                DataPool = testCase.Pool));
        end

        function unpackedDayFolderIsNotRead(testCase)
            % The layout before 2026-12-01: the day unpacked into a folder.
            day = fullfile(yearFolder(testCase), "2020-01-14");
            mkdir(day);
            copyfile(excerpt("KBR1B_2020-01-14_Y_04.txt"), day);
            verifyMissing(testCase, @() gracefoReading.poolFiles("GRACEFO-L1B", "2020-01-14", ...
                DataPool = testCase.Pool, Pattern = "KBR1B_*.txt"));
        end
    end
end

% ------------------------------------------------------------------------

function verifyMissing(testCase, fcn)
% FCN raises the missing-archive error: gracefoReading:poolFiles:missingArchive
% from gracefoReading 3.0.0, gracefoReading:poolFiles:Missing before it.
    missingIds = ["gracefoReading:poolFiles:missingArchive", "gracefoReading:poolFiles:Missing"];
    raised = [];
    try
        fcn();
    catch err
        raised = err;
    end
    testCase.assertNotEmpty(raised, "No error: the day without an archive was found.");
    testCase.verifyTrue(ismember(string(raised.identifier), missingIds), ...
        "Unexpected identifier " + raised.identifier + "; expected one of " + join(missingIds, ", ") + ".");
end

function f = excerpt(name)
% The committed excerpt NAME (GRACE-FO L1B RL04, 2020) below tests/data/excerpts.
    day = extractBetween(name, "_", "_");
    f = string(fullfile(fileparts(mfilename("fullpath")), "data", "excerpts", ...
        "GRACEFO", "L1B", "RL04", "2020", day(1), name));
end

function y = yearFolder(testCase)
    y = string(fullfile(testCase.Pool, "GRACEFO", "L1B", "RL04", "2020"));
end

function plantArchive(testCase, names)
% gracefo_1B_2020-01-08_RL04.ascii.noLRI.tgz holding NAMES (excerpts of
% 2020-01-08) inside a folder of its own, written to the year folder.
    stage = string(tempname);
    inner = fullfile(stage, "gracefo_1B_2020-01-08_RL04");
    mkdir(inner);
    cleanup = onCleanup(@() rmdir(stage, "s"));
    for n = names
        copyfile(excerpt(n), inner);
    end
    if ~isfolder(yearFolder(testCase))
        mkdir(yearFolder(testCase));
    end
    tar(fullfile(yearFolder(testCase), "gracefo_1B_2020-01-08_RL04.ascii.noLRI.tgz"), ...
        "gracefo_1B_2020-01-08_RL04", stage);
end
