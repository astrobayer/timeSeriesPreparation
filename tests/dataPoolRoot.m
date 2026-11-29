function pool = dataPoolRoot(testCase, need)
%DATAPOOLROOT  The data pool root of a real-data test, resolved by the data pool convention.
%
%   DESCRIPTION
%     pool = dataPoolRoot(testCase, need) is the one place the tests read
%     the data pool location. It asks timeSeriesPreparation.internal.
%     dataPool, the toolbox's one resolver (docs/DATA_POOL.md section 1):
%     DATAPOOL, then the preference astrobayer/dataPool, then, for one
%     release with the warning timeSeriesPreparation:dataPool:
%     deprecatedVariable, READING_DATA_POOL. When none is set the calling
%     test is incomplete (an assumption, never a pass), and the message
%     names DATAPOOL and NEED, the work package that reads the pool (e.g.
%     "D-9"). pool is a string scalar; that it holds the file is checked
%     by the caller, as before.
%
%   COVERAGE
%     None of its own: a helper of the realdata tests (TestCrnVerification,
%     TestDefectCatalogueRealData, TestIntegrationRealData and
%     TestTemplatesRealData), which exercise it whenever they run. No fast
%     test calls it (2.0.0): those read tests/data/excerpts (excerptFile).
%
%   ---------------------------------------------------------------------
%   timeSeriesPreparation v2.0.0 | 2026-11-28 22:16 (CET, UTC+01:00) | Matthias Weigelt with the help of Claude Code (Anthropic)

    arguments
        testCase (1,1) matlab.unittest.TestCase
        need (1,1) string
    end
    try
        pool = timeSeriesPreparation.internal.dataPool();
    catch err
        if err.identifier ~= "timeSeriesPreparation:dataPool:notSet"
            rethrow(err);
        end
        pool = "";
    end
    testCase.assumeNotEmpty(char(pool), ...
        "The data pool is not set: set DATAPOOL (" + need + " reads the data pool).");
end
