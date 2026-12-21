function f = gracefoReadingFixture(testCase, name)
%GRACEFOREADINGFIXTURE  One of gracefoReading's committed real-data excerpts, for a fast test.
%
%   DESCRIPTION
%     f = gracefoReadingFixture(testCase, name) is the one place the tests
%     find a file of gracefoReading's committed real data:
%     <gracefoReading>/tests/data/realdata/<name>, where <gracefoReading>
%     is the root of the gracefoReading on the path (the folder above
%     +gracefoReading). gracefoReading 4.1.1 moved these files there from
%     tests/realdata; the files themselves did not change (SHA-256 of
%     THR1B_2020-01-01_C_04.txt, TN-01_SOE.txt, MAS1B_2020-01-01_C_04.txt
%     and ACC1B_2008-01-01_A_02.dat equal at gracefoReading v2.2.0 and
%     v6.0.1). Older gracefoReadings are not searched: CI pins one version
%     and this helper reads that version's layout (4.1.1 or later).
%
%     testCase  matlab.unittest.TestCase scalar, the calling test.
%     name      string scalar, the file name, e.g. "THR1B_2020-01-01_C_04.txt".
%     f         string scalar, the file's absolute path.
%
%     The calling test is incomplete (an assumption, never a pass) when
%     gracefoReading is not on the path. A gracefoReading that resolves
%     but lacks the file fails the test (an assertion): the file is
%     committed there, so its absence is a wrong checkout, not missing data.
%
%   COVERAGE
%     None of its own: a helper of TestArcContract, TestConfig, TestMask,
%     TestQcPort and tNgfQcScreen, which exercise it whenever they run.
%
%   ---------------------------------------------------------------------
%   timeSeriesPreparation v4.1.0 | 2026-12-19 16:30 (CET, UTC+01:00) | Matthias Weigelt with the help of Claude Opus 5.5 (Anthropic)

    arguments
        testCase (1,1) matlab.unittest.TestCase
        name (1,1) string
    end
    testCase.assumeNotEmpty(meta.package.fromName("gracefoReading"), ...
        "gracefoReading is not on the path.");
    root = fileparts(fileparts(which("gracefoReading.readL1b")));
    f = string(fullfile(root, "tests", "data", "realdata", name));
    testCase.assertTrue(isfile(f), "gracefoReading resolves (" + root + ...
        "), but its tests/data/realdata lacks " + name + " (needs gracefoReading 4.1.1 or later).");
end
