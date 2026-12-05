classdef TestDataSources < matlab.unittest.TestCase
%TESTDATASOURCES  tests/data/SOURCES.json records every committed excerpt, and the tests read them.
%
%   DESCRIPTION
%     Since 2.0.0 the fast tests read only committed excerpts
%     (tests/data/excerpts, cut by tests/data/make_excerpts.m; plan
%     PLAN_USER_DATA_LEAN_CI D4), and nothing downloads. tests/data/
%     SOURCES.json (schema 2) is their provenance record, written by the
%     cutting script: per excerpt the file (its path below excerpts/, one
%     folder per day), the source (the day's archive in the pool and the
%     member, docs/DATA_POOL.md 3), the source's SHA-256, the cut
%     in GPS seconds of the day, the records, the excerpt's SHA-256 and
%     size, the tests that read it (Class/method, comma-separated) and the
%     licence. This class ties the record to the files and the tests,
%     without a pool. Six findings, each from the record, the folder and
%     the code (comment lines removed) of the test classes:
%       entry     - a field missing or of the wrong kind, a duplicate file,
%                   an absolute path or "..", a cut outside [0, 86400];
%       content   - a recorded file absent, or its SHA-256 or size not the
%                   record's;
%       unrecorded- a file below excerpts/ (other than README.md) that the
%                   record lacks;
%       size      - a file above 1 MiB, or more than 5 MiB in all (D4);
%       unread    - a readBy test whose class or method does not exist, or
%                   whose class does not name the excerpt's product (as a
%                   string literal) and its date;
%       readme    - the table of excerpts/README.md is not the record's
%                   (both are written by make_excerpts.m from one list).
%
%   COVERAGE
%     contract    - the repository's record parses at schema 2 and has none
%                   of the six findings.
%     robustness  - each finding fires on a planted record, folder or test
%                   text, and the healthy planted case is silent.
%
%   ---------------------------------------------------------------------
%   timeSeriesPreparation v2.2.1 | 2026-12-01 12:00 (CET, UTC+01:00) | Matthias Weigelt with the help of Claude Code (Anthropic)

    properties (Constant)
        FileLimit = 2^20            % D4: 1 MB per file (read as MiB)
        TotalLimit = 5 * 2^20       % D4: 5 MB per repository (MiB)
    end

    properties
        Record
        Folder
        Tests
    end

    methods (TestClassSetup)
        function readRecord(testCase)
            here = string(fileparts(mfilename("fullpath")));
            testCase.Record = jsondecode(fileread(fullfile(here, "data", "SOURCES.json")));
            testCase.Folder = fullfile(here, "data", "excerpts");
            testCase.Tests = here;
        end
    end

    methods (Test, TestTags = {'contract'})
        function recordParsesAtSchemaTwo(testCase)
            testCase.verifyEqual(testCase.Record.schema, 2);
            testCase.verifyNotEmpty(testCase.Record.excerpts);
            testCase.verifyEmpty(entryFindings(testCase.Record.excerpts));
        end

        function everyFileIsTheRecordedOne(testCase)
            testCase.verifyEmpty(contentFindings(testCase.Record.excerpts, testCase.Folder));
        end

        function noFileIsUnrecorded(testCase)
            testCase.verifyEmpty(unrecordedFindings(testCase.Record.excerpts, testCase.Folder));
        end

        function withinTheSizeLimits(testCase)
            testCase.verifyEmpty(sizeFindings(testCase.Record.excerpts, ...
                testCase.FileLimit, testCase.TotalLimit));
        end

        function everyExcerptIsReadByItsTests(testCase)
            testCase.verifyEmpty(unreadFindings(testCase.Record.excerpts, ...
                testTexts(testCase.Tests)));
        end

        function readmeTableIsTheRecord(testCase)
            testCase.verifyEmpty(readmeFindings(testCase.Record.excerpts, ...
                readlines(fullfile(testCase.Folder, "README.md"))));
        end
    end

    methods (Test, TestTags = {'robustness'})
        function entryDefectsFire(testCase)
            e = healthy();
            e(2) = e(1);                                   % duplicate file
            e(2).cutSeconds = [100 90000];                 % and a cut beyond the day
            testCase.verifyEqual(numel(entryFindings(e)), 2);
            e = healthy();
            e.file = '../ACT1B_2020-01-02_C_04.txt';
            testCase.verifyEqual(numel(entryFindings(e)), 1);
        end

        function changedFileFires(testCase)
            [e, folder] = plantedFolder(testCase);
            writelines("changed", fullfile(folder, "GRACEFO", "a.txt"));
            testCase.verifyEqual(numel(contentFindings(e, folder)), 1);
            delete(fullfile(folder, "GRACEFO", "a.txt"));
            testCase.verifyEqual(numel(contentFindings(e, folder)), 1);
        end

        function unrecordedFileFires(testCase)
            [e, folder] = plantedFolder(testCase);
            testCase.verifyEmpty(unrecordedFindings(e, folder));
            writelines("stray", fullfile(folder, "GRACEFO", "b.txt"));
            testCase.verifyEqual(numel(unrecordedFindings(e, folder)), 1);
        end

        function oversizeFires(testCase)
            e = [healthy(); healthy()];
            e(1).bytes = 2^20 + 1;
            e(2).file = 'GRACEFO/L1B/RL04/2020/2020-01-03/ACT1B_2020-01-03_C_04.txt';
            e(2).bytes = 2^20;
            testCase.verifyEqual(numel(sizeFindings(e, 2^20, 5 * 2^20)), 1);
            testCase.verifyEqual(numel(sizeFindings(e, 2^21, 2^21)), 1, "the total");
        end

        function unreadExcerptFires(testCase)
            e = healthy();
            texts = struct("TestX", "function dc1(testCase)" + newline + ...
                "readDay(testCase, ""ACT1B"", ""2020-01-02"", ""C"")");
            testCase.verifyEmpty(unreadFindings(e, texts), "the healthy case");
            e.readBy = 'TestX/dc9';                         % no such method
            testCase.verifyEqual(numel(unreadFindings(e, texts)), 1);
            e.readBy = 'TestX/dc1';
            texts.TestX = replace(texts.TestX, "2020-01-02", "2020-01-03");
            testCase.verifyEqual(numel(unreadFindings(e, texts)), 1, "the date");
        end
    end
end

% ------------------------------------------------------------------------

function findings = entryFindings(e)
% Fields and kinds; one file once; relative paths; cuts within the day.
    findings = strings(0, 1);
    need = ["file" "source" "sha256Source" "cutSeconds" "records" "sha256" "bytes" ...
            "readBy" "licence"];
    e = cellOf(e);
    files = strings(numel(e), 1);
    for k = 1:numel(e)
        missing = need(~isfield(e{k}, need));
        if ~isempty(missing)
            findings(end + 1, 1) = "entry " + k + ": no " + strjoin(missing, ", "); %#ok<AGROW>
            continue
        end
        f = string(e{k}.file);
        files(k) = f;
        if startsWith(f, ["/" "\"]) || contains(f, ":") || contains(f, "..")
            findings(end + 1, 1) = f + ": not a relative path below excerpts/"; %#ok<AGROW>
        end
        c = e{k}.cutSeconds;
        if numel(c) ~= 2 || c(1) < 0 || c(2) > 86400 || c(1) >= c(2)
            findings(end + 1, 1) = f + ": cut outside [0, 86400]"; %#ok<AGROW>
        end
        if any(strlength(string({e{k}.sha256, e{k}.sha256Source})) ~= 64) || ...
                string(e{k}.licence) == "" || string(e{k}.readBy) == ""
            findings(end + 1, 1) = f + ": digest, licence or readBy malformed"; %#ok<AGROW>
        end
    end
    [u, ~, j] = unique(files(files ~= ""));
    for d = u(accumarray(j, 1) > 1)'
        findings(end + 1, 1) = d + ": recorded twice"; %#ok<AGROW>
    end
end

function findings = contentFindings(e, folder)
    findings = strings(0, 1);
    for r = cellOf(e)'
        f = fullfile(folder, replace(string(r{1}.file), "/", filesep));
        if ~isfile(f)
            findings(end + 1, 1) = r{1}.file + ": not in tests/data/excerpts"; %#ok<AGROW>
        elseif dir(f).bytes ~= r{1}.bytes || ...
                timeSeriesPreparation.internal.fileSha256(f) ~= string(r{1}.sha256)
            findings(end + 1, 1) = r{1}.file + ": size or SHA-256 not the record's"; %#ok<AGROW>
        end
    end
end

function findings = unrecordedFindings(e, folder)
    findings = strings(0, 1);
    listed = string(cellfun(@(r) r.file, cellOf(e), "UniformOutput", false));
    for d = dir(fullfile(folder, "**", "*"))'
        if d.isdir || (string(d.name) == "README.md" && string(d.folder) == string(folder))
            continue
        end
        rel = replace(extractAfter(string(fullfile(d.folder, d.name)), ...
            strlength(string(folder)) + 1), filesep, "/");
        if ~ismember(rel, listed)
            findings(end + 1, 1) = rel + ": below excerpts/, not in SOURCES.json"; %#ok<AGROW>
        end
    end
end

function findings = sizeFindings(e, fileLimit, totalLimit)
    findings = strings(0, 1);
    e = cellOf(e);
    bytes = cellfun(@(r) r.bytes, e);
    for k = find(bytes > fileLimit)'
        findings(end + 1, 1) = e{k}.file + ": " + bytes(k) + " bytes, above the file limit"; %#ok<AGROW>
    end
    if sum(bytes) > totalLimit
        findings(end + 1, 1) = sum(bytes) + " bytes in all, above the total limit";
    end
end

function findings = unreadFindings(e, texts)
% Each readBy Class/method exists, and the class names the product and date.
    findings = strings(0, 1);
    for r = cellOf(e)'
        [~, name] = fileparts(string(r{1}.file));
        parts = split(name, "_");
        for by = strtrim(split(string(r{1}.readBy), ","))'
            cls = extractBefore(by, "/");
            method = extractAfter(by, "/");
            if ~isfield(texts, cls) || ~contains(texts.(cls), "function " + method + "(")
                findings(end + 1, 1) = r{1}.file + ": " + by + " does not exist"; %#ok<AGROW>
            elseif ~contains(texts.(cls), parts(2)) || ...
                    ~contains(texts.(cls), """" + parts(1) + """")
                findings(end + 1, 1) = r{1}.file + ": " + cls + " names not " + ...
                    parts(1) + " of " + parts(2); %#ok<AGROW>
            end
        end
    end
end

function findings = readmeFindings(e, lines)
% The README rows, as make_excerpts.m writes them, in the record's order.
    findings = strings(0, 1);
    rows = lines(startsWith(lines, "| `"));
    e = cellOf(e);
    if numel(rows) ~= numel(e)
        findings(end + 1, 1) = numel(rows) + " README rows for " + numel(e) + " excerpts";
        return
    end
    for k = 1:numel(e)
        r = e{k};
        want = string(sprintf("| `%s` | %g-%g | %d | %d | `%s` | %s |", r.file, ...
            r.cutSeconds, r.records, r.bytes, r.sha256Source, r.readBy));
        if strtrim(rows(k)) ~= want
            findings(end + 1, 1) = "README row " + k + " is not the record's"; %#ok<AGROW>
        end
    end
end

function texts = testTexts(here)
% The code of every test class in tests/ (comment lines removed), by class.
    texts = struct();
    for d = dir(fullfile(here, "Test*.m"))'
        code = readlines(fullfile(d.folder, d.name));
        code = code(~startsWith(strtrim(code), "%"));
        texts.(extractBefore(string(d.name), ".m")) = join(code, newline);
    end
end

function c = cellOf(e)
    if isstruct(e)
        c = num2cell(e(:));
    else
        c = e(:);
    end
end

function e = healthy()
    e = struct("file", 'GRACEFO/L1B/RL04/2020/2020-01-02/ACT1B_2020-01-02_C_04.txt', ...
        "source", 'GRACEFO/L1B/RL04/2020/gracefo_1B_2020-01-02_RL04.ascii.*.tgz > ACT1B_2020-01-02_C_04.txt', ...
        "sha256Source", repmat('a', 1, 64), "cutSeconds", [0 3600], "records", 3600, ...
        "sha256", repmat('b', 1, 64), "bytes", 1000, "readBy", 'TestX/dc1', ...
        "licence", 'planted');
end

function [e, folder] = plantedFolder(testCase)
% A folder holding one recorded file, GRACEFO/a.txt.
    folder = string(testCase.applyFixture( ...
        matlab.unittest.fixtures.TemporaryFolderFixture).Folder);
    mkdir(fullfile(folder, "GRACEFO"));
    f = fullfile(folder, "GRACEFO", "a.txt");
    writelines("planted", f);
    e = healthy();
    e.file = 'GRACEFO/a.txt';
    e.bytes = dir(f).bytes;
    e.sha256 = char(timeSeriesPreparation.internal.fileSha256(f));
end
