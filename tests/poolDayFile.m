function f = poolDayFile(testCase, product, day, pattern, need, options)
%POOLDAYFILE  One file of a pool day, read from the day's archives as downloaded (realdata tests).
%
%   DESCRIPTION
%     f = poolDayFile(testCase, product, day, pattern, need) is the one
%     place the tests take a GRACE-FO or GRACE Level-1A/1B day from the
%     data pool (docs/DATA_POOL.md sections 2 and 3, revision of
%     2026-12-01): the pool holds the archives as downloaded
%     (GRACEFO/L1B/RL04/<yyyy>/gracefo_1B_<yyyy-mm-dd>_RL04.ascii.
%     <noLRI|LRI|ACX|ACX2>.tgz, the same for L1A with <noLRI|LRI|ACX2>;
%     GRACE/L1B/JPL/RL02/<yyyy>/grace_1B_<yyyy-mm-dd>_02.tar.gz), never
%     unpacked day folders, which are not read. gracefoReading.poolFiles
%     (gracefoReading 2.2.0) opens the archives, extracts them into
%     <pool>/cache/gracefoReading/ (or below tempdir when the pool is not
%     writable), reuses that while the archive is unchanged, and finds the
%     members by name at any depth.
%     product is one of poolFiles' products ("GRACEFO-L1B", "GRACEFO-L1A",
%     "GRACE-L1B"), day a "yyyy-mm-dd" string, pattern a file-name pattern
%     such as "ACT1B_2020-01-02_C_*.txt", need the work package that reads
%     the day (named in the messages). f is the absolute path of the first
%     matching member, a string scalar.
%
%     The calling test is incomplete (an assumption, never a pass) when no
%     pool is set (dataPoolRoot), gracefoReading or its poolFiles is not on
%     the path, the day's archive is absent (gracefoReading:poolFiles:
%     missingArchive; the old id gracefoReading:poolFiles:Missing is still
%     accepted for gracefoReading < 3.0.0) or no member matches pattern.
%     Any other error, e.g. an archive that cannot be opened, is raised: a
%     broken download fails the test, it is never skipped.
%
%     Option DataPool (string, default "") takes the pool from the caller
%     instead of the environment; the fast test TestPoolDayFile passes a
%     temporary pool with planted archives.
%
%   COVERAGE
%     contract, robustness - TestPoolDayFile (fast): members found and
%                   read, the cache reused and renewed with the archive, a
%                   corrupt archive raises, a missing one is
%                   gracefoReading:poolFiles:missingArchive (or :Missing
%                   before gracefoReading 3.0.0). Exercised on the full
%                   days by TestCrnVerification, TestDefectCatalogueRealData,
%                   TestIntegrationRealData and TestTemplatesRealData.
%
%   ---------------------------------------------------------------------
%   timeSeriesPreparation v3.0.0 | 2026-12-04 12:00 (CET, UTC+01:00) | Matthias Weigelt with the help of Claude Code (Anthropic)

    arguments
        testCase (1,1) matlab.unittest.TestCase
        product (1,1) string
        day (1,1) string
        pattern (1,1) string
        need (1,1) string
        options.DataPool (1,1) string = ""
    end
    pool = options.DataPool;
    if pool == ""
        pool = dataPoolRoot(testCase, need);
    end
    testCase.assumeNotEmpty(meta.package.fromName("gracefoReading"), ...
        "gracefoReading is not on the path.");
    testCase.assumeNotEmpty(which("gracefoReading.poolFiles"), ...
        "gracefoReading has no poolFiles (needs 2.2.0 or later); " + need + " reads the archives.");
    try
        files = gracefoReading.poolFiles(product, day, DataPool = pool, Pattern = pattern);
    catch err
        % missingArchive from gracefoReading 3.0.0, Missing before it.
        missingIds = ["gracefoReading:poolFiles:missingArchive", "gracefoReading:poolFiles:Missing"];
        if ~any(err.identifier == missingIds)
            rethrow(err);
        end
        testCase.assumeFail(need + ": " + string(err.message));
    end
    testCase.assumeNotEmpty(files, need + ": no " + pattern + " in the " + product + ...
        " archives of " + day + " below " + pool);
    f = string(files(1));
end
