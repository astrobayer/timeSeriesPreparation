function record = make_excerpts(options)
%MAKE_EXCERPTS  Cut the committed test excerpts from the real files in the data pool.
%
%   SYNTAX
%     record = make_excerpts()
%     record = make_excerpts(DataPool = folder, Check = true)
%
%   DESCRIPTION
%     The fast tests (every pull request) read only files committed below
%     tests/data/excerpts/ (plan PLAN_USER_DATA_LEAN_CI D4, 2026-11-29). This
%     script is the one authority on how each one was made: the CUTS table
%     below names the excerpt (its path below excerpts/, one folder per
%     day), the window of GPS seconds of the file's day [first, last) and
%     the test that reads it. The source is the file of the same name in
%     the day's archive as downloaded (docs/DATA_POOL.md sections 2 and 3,
%     revision of 2026-12-01: in GRACEFO/L1B/RL04/<yyyy>/,
%     gracefo_1B_<yyyy-mm-dd>_RL04.ascii.<noLRI|LRI|ACX|ACX2>.tgz; in
%     GRACE/L1B/JPL/RL02/<yyyy>/, grace_1B_<yyyy-mm-dd>_02.tar.gz), taken out by
%     gracefoReading.poolFiles (gracefoReading 2.2.0), which extracts into
%     the pool's cache; unpacked day folders are not read. Each excerpt keeps the
%     upstream name and format, so the readers are tested as they are:
%       - GRACE-FO Level-1B ASCII (YAML header): the data lines whose first
%         column (GPS seconds past 2000-01-01 12:00) falls in the window;
%         num_records, time_coverage_start/stop and start/stop_time_epoch_
%         secs of the header are set to the cut, nothing else changes;
%       - classic GRACE Level-1B binary (RL02): the fixed-length records
%         (gracefoReading.internal.classicLayout) whose time falls in the
%         window; NUMBER OF DATA RECORDS, TIME FIRST/LAST OBS and FILESIZE
%         of the 80-character header records are set to the cut, padded to
%         their width.
%     A window of [0 86400] copies the file unchanged. It writes the
%     provenance record tests/data/SOURCES.json (schema 2) and the table of
%     tests/data/excerpts/README.md from the same rows: source ("<archive
%     below the pool> > <member>", the archive's kind as a "*"), its
%     SHA-256, the cut, the excerpt's SHA-256, records and size. With Check,
%     nothing is written; the excerpts are cut into a temporary folder and
%     compared byte for byte with the committed ones (an error on any
%     difference), which is how a changed source or script is noticed.
%
%   OPTIONS
%     DataPool  (1,1) string   [""]     Pool root; "" asks timeSeriesPreparation.
%                                       internal.dataPool.
%     Check     (1,1) logical  [false]  Compare instead of write.
%
%   OUTPUTS
%     record  (n,1) struct  -  One row per excerpt, as SOURCES.json holds it.
%
%   ERRORS
%     Source:
%       timeSeriesPreparation:make_excerpts:missingSource - the day's
%           archive of a CUTS row is absent, or holds no member of its name.
%       timeSeriesPreparation:make_excerpts:emptyCut - a window holds no
%           record.
%     Check:
%       timeSeriesPreparation:make_excerpts:differs - an excerpt differs
%           from its cut.
%
%   LIMITATIONS
%     Needs gracefoReading 2.2.0 or later on the path (poolFiles,
%     classicLayout) and the days' archives in the pool; it is run by hand,
%     never by a test. The limits of D4 (1 MB
%     per file, 5 MB in all) are checked by tests/TestDataSources.m.
%
%   ---------------------------------------------------------------------
%   timeSeriesPreparation v4.0.2 | 2026-12-04 12:00 (CET, UTC+01:00) | Matthias Weigelt with the help of Claude Code (Anthropic)

    arguments
        options.DataPool (1,1) string = ""
        options.Check (1,1) logical = false
    end
    here = string(fileparts(mfilename("fullpath")));
    pool = options.DataPool;
    if pool == ""
        pool = timeSeriesPreparation.internal.dataPool();
    end
    out = fullfile(here, "excerpts");
    if options.Check
        out = string(tempname);
        mkdir(out);
        cleanup = onCleanup(@() rmdir(out, "s"));
    end

    cuts = CUTS();
    record = struct([]);
    for k = 1:size(cuts, 1)
        rel = cuts{k, 1};
        src = sourceFile(pool, rel);
        dst = fullfile(out, replace(rel, "/", filesep));
        if ~isfolder(fileparts(dst)), mkdir(fileparts(dst)); end
        if isequal(cuts{k, 2}, [0 86400])
            copyfile(src, dst);
            lines = splitlines(string(fileread(src)));
            h = find(startsWith(lines, "# End of YAML header"), 1);
            n = nnz(strlength(lines(h + 1:end)) > 0);
        elseif endsWith(rel, ".dat")
            n = cutClassic(src, dst, cuts{k, 2});
        else
            n = cutYaml(src, dst, cuts{k, 2});
        end
        f = dir(dst);
        row = struct("file", rel, "source", sourceName(rel), ...
            "sha256Source", timeSeriesPreparation.internal.fileSha256(src), ...
            "cutSeconds", cuts{k, 2}, "records", n, ...
            "sha256", timeSeriesPreparation.internal.fileSha256(dst), ...
            "bytes", f.bytes, "readBy", cuts{k, 3}, "licence", licence(rel));
        record = [record; row]; %#ok<AGROW>
    end

    if options.Check
        for k = 1:numel(record)
            committed = fullfile(here, "excerpts", replace(record(k).file, "/", filesep));
            if ~isfile(committed) || ...
                    timeSeriesPreparation.internal.fileSha256(committed) ~= record(k).sha256
                error("timeSeriesPreparation:make_excerpts:differs", "%s differs from its cut.", record(k).file);
            end
        end
        fprintf("make_excerpts: %d excerpts match their cuts.\n", numel(record));
        return
    end
    writeRecord(here, record);
    fprintf("make_excerpts: %d excerpts, %.2f MB, written below %s\n", numel(record), ...
        sum([record.bytes]) / 2^20, out);
end

function c = CUTS()
% Excerpt (relative to excerpts/, <...>/<yyyy-mm-dd>/<upstream name>),
% window [first, last) in GPS seconds of the file's day, the tests that
% read it. The source is the member of that name in the day's archive.
    L1B = "GRACEFO/L1B/RL04/2020/";
    c = {
        L1B + "2020-01-18/ACT1B_2020-01-18_D_04.txt", [17000 86400], "TestDefectCatalogue/dc1SafeMode"
        L1B + "2020-01-19/ACT1B_2020-01-19_D_04.txt", [0 86400],     "TestDefectCatalogue/dc1SafeMode"
        L1B + "2020-01-22/ACT1B_2020-01-22_D_04.txt", [0 45000],     "TestDefectCatalogue/dc1SafeMode"
        L1B + "2020-01-14/KBR1B_2020-01-14_Y_04.txt", [78000 86400], "TestDefectCatalogue/dc2DayBoundaryGap, TestDefectCatalogue/dc4SnrDrop"
        L1B + "2020-01-15/KBR1B_2020-01-15_Y_04.txt", [0 6000],      "TestDefectCatalogue/dc2DayBoundaryGap"
        L1B + "2020-01-08/KBR1B_2020-01-08_Y_04.txt", [70000 83000], "TestDefectCatalogue/dc3GapsInsideADay"
        L1B + "2020-07-09/KBR1B_2020-07-09_Y_04.txt", [80000 86400], "TestDefectCatalogue/dc3GapsInsideADay, TestDefectCatalogue/dc5KbrPhaseBreak"
        L1B + "2020-07-12/KBR1B_2020-07-12_Y_04.txt", [59000 64000], "TestDefectCatalogue/dc4SnrDrop"
        L1B + "2020-07-01/KBR1B_2020-07-01_Y_04.txt", [12000 15000], "TestDefectCatalogue/dc5KbrPhaseBreak"
        L1B + "2020-01-08/ACT1B_2020-01-08_C_04.txt", [68400 72000], "TestDefectCatalogue/dc6ClockExtrapolationReported"
        L1B + "2020-01-09/KBR1B_2020-01-09_Y_04.txt", [0 3600],      "TestDefectCatalogue/dc7TimeTagBiasReported"
        L1B + "2020-01-04/THR1B_2020-01-04_D_04.txt", [61200 64800], "TestDefectCatalogue/dc8ThrusterHeavyDay, TestTemplates/realThrusterDay"
        L1B + "2020-01-04/ACT1B_2020-01-04_D_04.txt", [61200 64800], "TestDefectCatalogue/dc8ThrusterHeavyDay, TestTemplates/realThrusterDay"
        "GRACE/L1B/JPL/RL02/2008/2008-07-02/ACC1B_2008-07-02_A_02.dat", [0 3600], "TestIntegration/classicDaysEndToEnd"
        "GRACE/L1B/JPL/RL02/2008/2008-07-02/ACC1B_2008-07-02_B_02.dat", [0 3600], "TestIntegration/classicDaysEndToEnd"
        "GRACE/L1B/JPL/RL02/2008/2008-07-02/THR1B_2008-07-02_A_02.dat", [0 3600], "TestIntegration/classicDaysEndToEnd"
        "GRACE/L1B/JPL/RL02/2008/2008-07-02/THR1B_2008-07-02_B_02.dat", [0 3600], "TestIntegration/classicDaysEndToEnd"
        };
end

function src = sourceFile(pool, rel)
% The member of the day's archive behind excerpt REL, extracted into the
% pool's cache by gracefoReading.poolFiles.
    [product, day, name] = sourceParts(rel);
    try
        files = gracefoReading.poolFiles(product, day, DataPool = pool, Pattern = name);
    catch err
        % missingArchive from gracefoReading 3.0.0, Missing before it.
        missingIds = ["gracefoReading:poolFiles:missingArchive", "gracefoReading:poolFiles:Missing"];
        if ~any(err.identifier == missingIds)
            rethrow(err);
        end
        files = strings(0, 1);
    end
    if isempty(files)
        error("timeSeriesPreparation:make_excerpts:missingSource", ...
            "%s is not in the pool (%s).", sourceName(rel), pool);
    end
    src = files(1);
end

function s = sourceName(rel)
% "<archive below the pool> > <member>", as SOURCES.json records it.
    [product, day, name] = sourceParts(rel);
    year = extractBefore(day, 5);
    if product == "GRACE-L1B"
        s = "GRACE/L1B/JPL/RL02/" + year + "/grace_1B_" + day + "_02.tar.gz > " + name;
    else
        s = "GRACEFO/L1B/RL04/" + year + "/gracefo_1B_" + day + "_RL04.ascii.*.tgz > " + name;
    end
end

function [product, day, name] = sourceParts(rel)
    parts = split(string(rel), "/");
    name = parts(end);
    day = parts(end - 1);
    product = "GRACEFO-L1B";
    if startsWith(rel, "GRACE/")
        product = "GRACE-L1B";
    end
end

function s = licence(rel)
    if startsWith(rel, "GRACEFO/")
        s = "NASA Earth Science Data and Information Policy (file header license:), " + ...
            "no restriction on reuse; NASA/JPL GRACE-FO Level-1B RL04, served by GFZ ISDC";
    else
        s = "NASA Earth Science Data and Information Policy, no restriction on reuse; " + ...
            "NASA/JPL GRACE Level-1B RL02, served by GFZ ISDC";
    end
end

function n = cutYaml(src, dst, win)
% GRACE-FO ASCII: header to "# End of YAML header", then data lines.
    lines = splitlines(string(fileread(src)));
    if lines(end) == "", lines(end) = []; end
    h = find(startsWith(lines, "# End of YAML header"), 1);
    head = lines(1:h);
    data = lines(h + 1:end);
    if isempty(data)
        t = zeros(0, 1);
    else
        t = str2double(extractBefore(data + " ", " "));
    end
    day0 = dayStart(head);
    keep = t - day0 >= win(1) & t - day0 < win(2);
    if isequal(win, [0 86400])
        keep(:) = true;
    end
    data = data(keep);
    n = numel(data);
    if n == 0 && ~isequal(win, [0 86400])
        error("timeSeriesPreparation:make_excerpts:emptyCut", "%s holds no record in [%g %g).", src, win);
    end
    if ~isequal(win, [0 86400])
        tk = t(keep);
        head = setField(head, "num_records", string(n));
        head = setField(head, "start_time_epoch_secs", string(tk(1)));
        head = setField(head, "stop_time_epoch_secs", string(tk(end)));
        head = setField(head, "time_coverage_start", isoOf(tk(1)));
        head = setField(head, "time_coverage_stop", isoOf(tk(end)));
    end
    writelines([head; data], dst, LineEnding = "\n");
end

function d0 = dayStart(head)
% GPS seconds past 2000-01-01 12:00 of 00:00 of the file's day, from
% time_coverage_start (the day the file is named after).
    line = head(contains(head, "time_coverage_start:"));
    day = datetime(extractBetween(line(1), "time_coverage_start: ", "T"), "InputFormat", "yyyy-MM-dd");
    d0 = days(day - datetime(2000, 1, 1)) * 86400 - 43200;
end

function s = isoOf(t)
% As the upstream header prints it: epoch 2000-01-01 12:00 plus seconds.
    s = string(datetime(2000, 1, 1, 12, 0, 0) + seconds(t), "yyyy-MM-dd'T'HH:mm:ss'.00Z'");
end

function head = setField(head, name, value)
    k = find(startsWith(strtrim(head), name + ":"), 1);
    head(k) = extractBefore(head(k), name) + name + ": " + value;
end

function n = cutClassic(src, dst, win)
% Classic binary: 80-character header records (each ended by a newline)
% through END OF HEADER, then fixed-length big-endian records whose first
% field is the int32 GPS second past 2000-01-01 12:00.
    fid = fopen(src, "r");
    bytes = fread(fid, Inf, "*uint8")';
    fclose(fid);
    stop = strfind(char(bytes), "END OF HEADER");
    headEnd = stop(1) + find(bytes(stop(1):end) == 10, 1) - 1;
    head = bytes(1:headEnd);
    body = bytes(headEnd + 1:end);
    [~, name] = fileparts(src);
    L = gracefoReading.internal.classicLayout(extractBefore(string(name), "_"));
    R = L.recordBytes;
    recs = reshape(body, R, []);
    t = double(swapbytes(typecast(reshape(recs(1:4, :), 1, []), "int32")));
    text = string(char(head));
    d0 = double(extractBefore(extractAfter(text, "TIME FIRST OBS(SEC PAST EPOCH): "), "."));
    d0 = d0 - mod(d0 + 43200, 86400);
    keep = t - d0 >= win(1) & t - d0 < win(2);
    n = nnz(keep);
    if n == 0
        error("timeSeriesPreparation:make_excerpts:emptyCut", "%s holds no record in [%g %g).", src, win);
    end
    recs = recs(:, keep);
    tk = t(keep);
    rows = splitlines(text);
    rows = rows(1:end - 1);
    newSize = numel(head) + numel(recs);
    rows = setRecord(rows, "TIME FIRST OBS(SEC PAST EPOCH)", obsText(tk(1)));
    rows = setRecord(rows, "TIME LAST OBS(SEC PAST EPOCH)", obsText(tk(end)));
    rows = setRecord(rows, "NUMBER OF DATA RECORDS", string(n));
    rows = setRecord(rows, "FILESIZE (BYTES)", string(newSize));
    newHead = uint8(char(join(rows, newline) + newline));
    assert(numel(newHead) == numel(head), "make_excerpts: the header changed length");
    fid = fopen(dst, "w");
    fwrite(fid, [newHead reshape(recs, 1, [])], "uint8");
    fclose(fid);
end

function s = obsText(t)
    s = sprintf("%.6f (%s)", t, string(datetime(2000, 1, 1, 12, 0, 0) + seconds(t), ...
        "yyyy-MM-dd HH:mm:ss.SS"));
end

function rows = setRecord(rows, key, value)
% A header record is "KEY<pad>: VALUE<pad>" of exactly 80 characters.
    k = find(startsWith(rows, key), 1);
    prefix = extractBefore(rows(k), ": ") + ": ";
    rows(k) = pad(prefix + value, strlength(rows(k)));
end

function writeRecord(here, record)
    s = struct("schema", 2, "note", "Provenance of tests/data/excerpts, written by " + ...
        "tests/data/make_excerpts.m. No test or setup downloads anything (2.0.0).", ...
        "excerpts", record);
    fid = fopen(fullfile(here, "SOURCES.json"), "w");
    fprintf(fid, "%s\n", jsonencode(s, PrettyPrint = true));
    fclose(fid);

    md = fullfile(here, "excerpts", "README.md");
    txt = readlines(md);
    k = find(txt == "<!-- table: written by make_excerpts.m -->", 1);
    rows = ["<!-- table: written by make_excerpts.m -->"
            ""
            "| File | Cut (GPS s of day) | Records | Bytes | Source SHA-256 | Read by |"
            "|---|---|---|---|---|---|"];
    for r = record'
        rows(end + 1, 1) = sprintf("| `%s` | %g-%g | %d | %d | `%s` | %s |", r.file, ...
            r.cutSeconds, r.records, r.bytes, r.sha256Source, r.readBy); %#ok<AGROW>
    end
    rows(end + 1) = "";
    rows(end + 1) = sprintf("Total: %d files, %d bytes (%.2f MB).", numel(record), ...
        sum([record.bytes]), sum([record.bytes]) / 2^20);
    writelines([txt(1:k - 1); rows], md, LineEnding = "\n");
end
