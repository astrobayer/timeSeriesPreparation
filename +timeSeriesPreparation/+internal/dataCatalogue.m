function c = dataCatalogue()
%DATACATALOGUE  The products this toolbox reads from the data pool, and who documents each.
%
%   SYNTAX
%     c = timeSeriesPreparation.internal.dataCatalogue()
%
%   DESCRIPTION
%     The one catalogue of the data this toolbox reads (plan
%     PLAN_USER_DATA_LEAN_CI D3, 2026-11-29). It owns no product, so it
%     names no download: each row points to the owner's docs/DATA_POOL.md
%     section 6, which says where to download the product and which files
%     to take. setup_timeSeriesPreparation prints it with [ok] or [missing]
%     per product; docs/DATA_POOL.md section 6 of this repository is the
%     same table, and tests/TestPoolReport.m keeps the two in step. The
%     folders are those of the upstream servers and hold the files as
%     downloaded (docs/DATA_POOL.md section 2, revision of 2026-12-01): the
%     Level-1A/1B days are the daily archives in year folders, never
%     unpacked day folders. Only the realdata tests (tag 'realdata',
%     started by hand) read these folders, through tests/poolDayFile.m and
%     gracefoReading.poolFiles; no function of the toolbox needs them.
%
%   INPUTS
%     (none)
%
%   OUTPUTS
%     c  (n,1) struct   -   One row per product. Fields, each (1,1) string:
%                           product, the product's name; folder, below the
%                           pool, with "/" and the placeholders <yyyy> and
%                           <yyyy-mm-dd>; files, the file names as
%                           downloaded, with the same placeholders and
%                           <a|b> for alternatives; fixed, the part of
%                           folder before the first placeholder; glob,
%                           files with every placeholder replaced by "*"
%                           (what setup looks for below fixed); owner, the
%                           toolbox that documents it; usedBy, the
%                           realdata tests that read it.
%
%   ACCURACY
%     Not applicable, because the function computes no number.
%
%   ERRORS
%     (none)
%
%   EXAMPLE
%     c = timeSeriesPreparation.internal.dataCatalogue();
%     disp([c.folder]')
%
%   LIMITATIONS
%     A product counts as present when its fixed folder holds at least one
%     file named like glob below it; which days the realdata tests read is
%     in docs/DATA_POOL.md section 6.
%
%   REFERENCES
%     docs/DATA_POOL.md sections 2, 3, 4 and 6; toolboxInstaller
%     PLAN_USER_DATA_LEAN_CI.md, D3.
%
%   See also setup_timeSeriesPreparation, timeSeriesPreparation.internal.dataPool.
%
%   ---------------------------------------------------------------------
%   timeSeriesPreparation v4.1.0 | 2026-12-05 14:00 (CET, UTC+01:00) | Matthias Weigelt with the help of Claude Code (Anthropic)

    rows = [
        "GRACE-FO Level-1B RL04, daily archives", "GRACEFO/L1B/RL04/<yyyy>/", ...
            "gracefo_1B_<yyyy-mm-dd>_RL04.ascii.<noLRI|LRI|ACX>.tgz", "gracefoReading", ...
            "TestDefectCatalogueRealData, TestIntegrationRealData, " + ...
            "TestTemplatesRealData, TestCrnVerification"
        "GRACE-FO Level-1A RL04, daily archives", "GRACEFO/L1A/RL04/<yyyy>/", ...
            "gracefo_1A_<yyyy-mm-dd>_RL04.ascii.<noLRI|LRI>.tgz", "gracefoReading", ...
            "TestCrnVerification"
        "GRACE Level-1B RL02 (JPL), daily archives", "GRACE/L1B/JPL/RL02/<yyyy>/", ...
            "grace_1B_<yyyy-mm-dd>_02.tar.gz", "gracefoReading", ...
            "TestIntegrationRealData"
        "ITSG non-conservative forces, GRACEFO-1", ...
            "ITSG/operational/GRACEFO-1/nonConservativeForces/<yyyy>/", ...
            "GRACEFO-1_nonConservativeForces_<yyyy-mm-dd>.txt.gz", "NonGravForces", ...
            "TestIntegrationRealData"
        ];
    c = struct("product", num2cell(rows(:, 1)), "folder", num2cell(rows(:, 2)), ...
        "files", num2cell(rows(:, 3)), ...
        "fixed", num2cell(extractBefore(rows(:, 2), "<")), ...
        "glob", num2cell(regexprep(rows(:, 3), "<[^>]*>", "*")), ...
        "owner", num2cell(rows(:, 4)), "usedBy", num2cell(rows(:, 5)));
end
