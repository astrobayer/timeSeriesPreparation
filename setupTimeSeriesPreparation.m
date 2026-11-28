function info = setupTimeSeriesPreparation(options)
%SETUPTIMESERIESPREPARATION  Install the toolbox: path, saved path, data pool and test data.
%
%   SYNTAX
%     setupTimeSeriesPreparation()
%     info = setupTimeSeriesPreparation(GracefoReading = folder)
%     info = setupTimeSeriesPreparation(DataPool = folder)
%     info = setupTimeSeriesPreparation(Save = false, TestData = false)
%
%   DESCRIPTION
%     Does the whole installation of this toolbox (data pool convention,
%     docs/DATA_POOL.md section 5; toolboxInstaller is deprecated since
%     2026-11-28). It adds the repository root (the folder holding
%     +timeSeriesPreparation) and demos/ to the MATLAB path and reports
%     whether the optional dependency gracefoReading resolves (CONCEPT 3.1).
%     With GracefoReading, that folder is added first; it must hold
%     +gracefoReading. With Save (the default), the path, with every folder
%     added here, is then written with savepath, so it survives a restart
%     of MATLAB; a savepath that fails (pathdef.m not writable) is a
%     warning, not an error, and the path of this session stays set.
%     With DataPool, that folder becomes the data pool of every astrobayer
%     toolbox: it is saved as the preference astrobayer/dataPool.
%     With TestData (the default), the files the real-data tests read
%     (tests/data/SOURCES.json, 15 sources, 2 069 MB) are downloaded
%     into their product folders below the pool (docs/DATA_POOL.md section
%     6). The size still to fetch is printed before the first download.
%     A source whose files are all there is skipped; a download is checked
%     against the SHA-256 the list records before anything is placed; a day
%     archive (.tgz, .tar.gz) is unpacked into its day folder and not kept;
%     a .gz file is stored as downloaded, since gracefoReading reads .gz.
%     An existing file is never overwritten. A failed source is a warning,
%     and the next source is tried. Without a pool (timeSeriesPreparation.
%     internal.dataPool) the test data are skipped with a warning. This
%     toolbox owns no product: its test data are gracefoReading's Level-1A
%     and Level-1B days and NonGravForces' ITSG file, which their owners do
%     not fetch yet, so it fetches them itself, into the owners' folders.
%     Calling it twice is harmless.
%
%   INPUTS
%     (none)
%
%   OPTIONS
%     GracefoReading  (1,1) string   [""]   Folder holding +gracefoReading, or
%                                           "" to leave the path as it is.
%     Verbose         (1,1) logical  [true] Print what was done and skipped.
%     Save            (1,1) logical  [true] Write the path with savepath
%                                           after it is set.
%     DataPool        (1,1) string   [""]   Data pool root, saved as the
%                                           preference astrobayer/dataPool;
%                                           "" resolves it (DATAPOOL, the
%                                           preference, READING_DATA_POOL).
%     TestData        (1,1) logical  [true] Download the missing test data
%                                           of tests/data/SOURCES.json.
%     Sources         (1,1) string   [""]   Test-data list to use instead of
%                                           tests/data/SOURCES.json (tests).
%     Downloader      (1,1) function_handle [@websave]
%                                           Called as Downloader(file, url)
%                                           to fetch one source (tests inject
%                                           a stub; nothing else should).
%
%   OUTPUTS
%     info  (1,1) struct   -   Fields: root (1,1) string, the repository
%                              root; version (1,1) string, from Contents.m;
%                              gracefoReading (1,1) logical, true when the
%                              optional dependency resolves; saved
%                              (1,1) logical, true when savepath wrote
%                              the path (false with Save = false or when
%                              savepath failed); dataPool (1,1) string, the
%                              pool used ("" when none was needed or none
%                              is set); testData (1,1) struct with the
%                              source ids, each (n,1) string: downloaded,
%                              present (skipped, already there) and failed,
%                              and MB (1,1) double, the size downloaded.
%
%   ACCURACY
%     Not applicable, because the function computes no number. Integrity
%     is the SHA-256 of each download against the list's record.
%
%   ERRORS
%     Input domain:
%       timeSeriesPreparation:setupTimeSeriesPreparation:noGracefoReading -
%           GracefoReading names a folder that does not hold +gracefoReading.
%
%   WARNINGS
%     Path:
%       timeSeriesPreparation:setupTimeSeriesPreparation:savepath - Save is
%           true and savepath returned a nonzero status or raised an error.
%     Test data:
%       timeSeriesPreparation:setupTimeSeriesPreparation:noDataPool -
%           TestData is true and no data pool is set; nothing is downloaded.
%       timeSeriesPreparation:setupTimeSeriesPreparation:testDataDownload -
%           the download of a source failed.
%       timeSeriesPreparation:setupTimeSeriesPreparation:testDataDigest - a
%           download, or a .gz file already in the pool, differs from the
%           recorded SHA-256; nothing is placed or overwritten.
%       timeSeriesPreparation:setupTimeSeriesPreparation:testDataMissing -
%           a source was placed but a file it lists is not there.
%
%   EXAMPLE
%     % Toolbox only, for this session; gracefoReading is resolved if it is
%     % already on the path. Without Save = false the path is also saved,
%     % and without TestData = false the test data are downloaded.
%     info = setupTimeSeriesPreparation(Verbose = false, Save = false, TestData = false);
%
%   LIMITATIONS
%     Does not check gracefoReading's version. Save writes the whole current
%     path, including folders other code added in this session. A day
%     archive is unpacked whole into its day folder (the convention keeps
%     every product of the day), so a Level-1B day takes about 0.5 GB on
%     disk. Files in the folders of 1.7.0 (GRACE RL02 without a day folder,
%     <pool>/GRACEFO-1/) are read by the tests for one release and are not
%     moved: moving a product is its owner's setup (MovePool). The
%     download asks nothing; TestData = false turns it off.
%
%   REFERENCES
%     docs/CONCEPT.md section 3.1; docs/DATA_POOL.md sections 1, 5 and 6.
%
%   See also timeSeriesPreparation.internal.dataPool, timeSeriesPreparation.internal.requirePackage, timeSeriesPreparationCiGate.
%
%   ---------------------------------------------------------------------
%   timeSeriesPreparation v1.7.0 | 2026-11-28 22:16 (CET, UTC+01:00) | Matthias Weigelt with the help of Claude Code (Anthropic)

    arguments
        options.GracefoReading (1,1) string = ""
        options.Verbose (1,1) logical = true
        options.Save (1,1) logical = true
        options.DataPool (1,1) string = ""
        options.TestData (1,1) logical = true
        options.Sources (1,1) string = ""
        options.Downloader (1,1) function_handle = @websave
    end

    root = string(fileparts(mfilename("fullpath")));
    if options.GracefoReading ~= ""
        if ~isfolder(fullfile(options.GracefoReading, "+gracefoReading"))
            error("timeSeriesPreparation:setupTimeSeriesPreparation:noGracefoReading", ...
                "%s does not hold +gracefoReading.", options.GracefoReading);
        end
        addpath(char(options.GracefoReading));
    end
    addpath(char(root), char(fullfile(root, "demos")));

    head = regexp(fileread(fullfile(root, "+timeSeriesPreparation", "Contents.m")), ...
        "% Version (\d+\.\d+\.\d+)", "tokens", "once");
    info = struct("root", root, "version", string(head{1}), ...
        "gracefoReading", ~isempty(meta.package.fromName('gracefoReading')), ...
        "saved", false, "dataPool", "", "testData", noTestData());

    if options.Save
        info.saved = writePath();
    end

    if options.Verbose
        fprintf("timeSeriesPreparation v%s at %s\n", info.version, root);
        if info.gracefoReading
            fprintf("  gracefoReading: resolves (%s)\n", ...
                fileparts(fileparts(which("gracefoReading.findGaps"))));
        else
            fprintf("  gracefoReading: not on the path (optional; L1B-specific functions refuse)\n");
        end
        if info.saved
            fprintf("  path saved (savepath)\n");
        end
    end

    if options.DataPool ~= ""
        setpref("astrobayer", "dataPool", char(options.DataPool));
        info.dataPool = options.DataPool;
        if options.Verbose
            fprintf("  data pool: %s (saved as the preference astrobayer/dataPool)\n", ...
                options.DataPool);
        end
    end

    if ~options.TestData
        if options.Verbose
            fprintf("  test data: skipped (TestData = false)\n");
        end
        return
    end
    try
        info.dataPool = timeSeriesPreparation.internal.dataPool(DataPool = options.DataPool);
    catch err
        if err.identifier ~= "timeSeriesPreparation:dataPool:notSet"
            rethrow(err);
        end
        warning("timeSeriesPreparation:setupTimeSeriesPreparation:noDataPool", ...
            "No data pool is set, so no test data are downloaded. %s", err.message);
        return
    end
    sources = options.Sources;
    if sources == ""
        sources = fullfile(root, "tests", "data", "SOURCES.json");
    end
    info.testData = fetchTestData(info.dataPool, sources, options.Downloader, options.Verbose);
end

function saved = writePath()
% savepath, with a failure reported as a warning: the session's path is set
% either way, and an installer must not stop on a read-only pathdef.m.
    try
        status = savepath();
        reason = "status " + status;
    catch err
        status = 1;
        reason = string(err.message);
    end
    saved = status == 0;
    if ~saved
        warning("timeSeriesPreparation:setupTimeSeriesPreparation:savepath", ...
            "savepath failed (%s); the path is set for this session only.", reason);
    end
end

function t = noTestData()
    t = struct("downloaded", strings(0, 1), "present", strings(0, 1), ...
        "failed", strings(0, 1), "MB", 0);
end

function t = fetchTestData(pool, sourcesFile, downloader, verbose)
% Every source of the list whose files are not all in the pool: download,
% check the SHA-256, place, check the listed files. One failed source is a
% warning; the others go on.
    t = noTestData();
    list = jsondecode(fileread(sourcesFile));
    sources = list.sources;
    if isstruct(sources)
        sources = num2cell(sources);
    end
    missing = false(numel(sources), 1);
    for k = 1:numel(sources)
        e = sources{k};
        files = poolFiles(pool, e);
        if all(arrayfun(@isfile, files))
            if storedAsDownloaded(e) && isfield(e, "sha256") && ...
                    timeSeriesPreparation.internal.fileSha256(files(1)) ~= string(e.sha256)
                warning("timeSeriesPreparation:setupTimeSeriesPreparation:testDataDigest", ...
                    "%s is in the pool with a SHA-256 other than the recorded %s; " + ...
                    "it is kept, not overwritten.", files(1), e.sha256);
                t.failed(end + 1, 1) = string(e.id);
            else
                t.present(end + 1, 1) = string(e.id);
            end
        else
            missing(k) = true;
        end
    end
    if verbose
        mb = sum(cellfun(@(e) e.MB, sources(missing)));
        fprintf("  test data: %d of %d sources missing, %.1f MB to download into %s\n", ...
            nnz(missing), numel(sources), mb, pool);
    end
    for k = find(missing)'
        e = sources{k};
        if placeSource(pool, e, downloader)
            t.downloaded(end + 1, 1) = string(e.id);
            t.MB = t.MB + e.MB;
            outcome = "downloaded";
        else
            t.failed(end + 1, 1) = string(e.id);
            outcome = "FAILED (see the warning)";
        end
        if verbose
            fprintf("    %s: %s\n", e.id, outcome);
        end
    end
    if verbose
        fprintf("  test data: %d downloaded (%.1f MB), %d already there, %d failed\n", ...
            numel(t.downloaded), t.MB, numel(t.present), numel(t.failed));
    end
end

function ok = placeSource(pool, e, downloader)
% Download one source into a temporary folder, check it, and place its
% files; false (after a warning) when any step fails.
    ok = false;
    work = string(tempname);
    mkdir(work);
    cleanup = onCleanup(@() rmdir(work, "s"));
    url = string(e.url);
    download = fullfile(work, regexprep(url, "^.*/", ""));
    try
        downloader(char(download), char(url));
    catch err
        warning("timeSeriesPreparation:setupTimeSeriesPreparation:testDataDownload", ...
            "%s: the download of %s failed (%s).", e.id, url, err.message);
        return
    end
    if isfield(e, "sha256")
        digest = timeSeriesPreparation.internal.fileSha256(download);
        if digest ~= string(e.sha256)
            warning("timeSeriesPreparation:setupTimeSeriesPreparation:testDataDigest", ...
                "%s: the download of %s has SHA-256 %s, not the recorded %s; " + ...
                "nothing is placed.", e.id, url, digest, e.sha256);
            return
        end
    end
    files = poolFiles(pool, e);
    target = fileparts(files(1));
    if ~isfolder(target)
        mkdir(target);
    end
    if endsWith(url, [".tgz" ".tar.gz"])
        unpacked = fullfile(work, "unpacked");
        untar(download, unpacked);
        for f = dir(fullfile(unpacked, "**", "*"))'
            destination = fullfile(target, f.name);
            if ~f.isdir && ~isfile(destination)
                movefile(fullfile(f.folder, f.name), destination);
            end
        end
    elseif ~isfile(files(1))
        movefile(download, files(1));
    end
    absent = files(~arrayfun(@isfile, files));
    if ~isempty(absent)
        warning("timeSeriesPreparation:setupTimeSeriesPreparation:testDataMissing", ...
            "%s: %s is not in the download.", e.id, absent(1));
        return
    end
    ok = true;
end

function files = poolFiles(pool, e)
% The absolute paths of a source's files (listed relative to the pool root).
    files = fullfile(pool, replace(string(e.files(:)), "/", filesep));
end

function tf = storedAsDownloaded(e)
% A source that is not an archive is stored as its download, so its file
% can be checked against the recorded SHA-256 after the fact.
    tf = ~endsWith(string(e.url), [".tgz" ".tar.gz"]);
end
