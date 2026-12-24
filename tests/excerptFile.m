function f = excerptFile(testCase, rel)
%EXCERPTFILE  The committed excerpt of a pool file, for a fast test.
%
%   DESCRIPTION
%     f = excerptFile(testCase, rel) is the one place the fast tests find
%     an excerpt: tests/data/excerpts/<rel>, where rel is "/"-separated,
%     one folder per day (<product folder>/<yyyy>/<yyyy-mm-dd>/<upstream
%     name>, the pool's layout before 2026-12-01); the file name is the
%     member its realdata twin reads from the day's archive
%     (tests/poolDayFile.m). The excerpts are
%     cut by tests/data/make_excerpts.m and recorded in tests/data/
%     SOURCES.json. A missing excerpt is a failure (it is committed), and
%     the calling test is incomplete when gracefoReading, which reads the
%     files, is not on the path. f is a string scalar.
%
%   COVERAGE
%     None of its own: a helper of TestDefectCatalogue, TestIntegration and
%     TestTemplates, which exercise it whenever they run; TestDataSources
%     checks that every excerpt is read by a test.
%
%   ---------------------------------------------------------------------
%   timeSeriesPreparation v4.2.0 | 2026-12-01 12:00 (CET, UTC+01:00) | Matthias Weigelt with the help of Claude Code (Anthropic)

    arguments
        testCase (1,1) matlab.unittest.TestCase
        rel (1,1) string
    end
    testCase.assumeNotEmpty(meta.package.fromName("gracefoReading"), ...
        "gracefoReading is not on the path.");
    f = string(fullfile(fileparts(mfilename("fullpath")), "data", "excerpts", ...
        replace(rel, "/", filesep)));
    testCase.assertTrue(isfile(f), "Committed excerpt missing: " + f);
end
