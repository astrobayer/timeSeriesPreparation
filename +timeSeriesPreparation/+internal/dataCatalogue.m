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
%     to take. setupTimeSeriesPreparation prints it with [ok] or [missing]
%     per product; docs/DATA_POOL.md section 6 of this repository is the
%     same table, and tests/TestSetup.m keeps the two in step. Only the
%     realdata tests (tag 'realdata', started by hand) read these folders;
%     no function of the toolbox needs them.
%
%   INPUTS
%     (none)
%
%   OUTPUTS
%     c  (n,1) struct   -   One row per product. Fields, each (1,1) string:
%                           product, the product's name; folder, below the
%                           pool, with "/" and the placeholders <yyyy> and
%                           <yyyy-mm-dd>; fixed, the part of folder before
%                           the first placeholder (what setup checks);
%                           owner, the toolbox that documents it; usedBy,
%                           the realdata tests that read it.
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
%     file below it; which days the realdata tests read is in
%     docs/DATA_POOL.md section 6.
%
%   REFERENCES
%     docs/DATA_POOL.md sections 4 and 6; toolboxInstaller
%     PLAN_USER_DATA_LEAN_CI.md, D3.
%
%   See also setupTimeSeriesPreparation, timeSeriesPreparation.internal.dataPool.
%
%   ---------------------------------------------------------------------
%   timeSeriesPreparation v2.0.2 | 2026-11-29 13:00 (CET, UTC+01:00) | Matthias Weigelt with the help of Claude Code (Anthropic)

    rows = [
        "GRACE-FO Level-1B RL04, one day per folder", "GRACEFO/L1B/RL04/<yyyy>/<yyyy-mm-dd>/", ...
            "gracefoReading", "TestDefectCatalogueRealData, TestIntegrationRealData, TestTemplatesRealData, TestCrnVerification"
        "GRACE-FO Level-1A RL04, one day per folder", "GRACEFO/L1A/RL04/<yyyy>/<yyyy-mm-dd>/", ...
            "gracefoReading", "TestCrnVerification"
        "GRACE Level-1B RL02 (JPL), one day per folder", "GRACE/L1B/JPL/RL02/<yyyy>/<yyyy-mm-dd>/", ...
            "gracefoReading", "TestIntegrationRealData"
        "ITSG non-conservative forces, GRACEFO-1", "ITSG/operational/GRACEFO-1/nonConservativeForces/<yyyy>/", ...
            "NonGravForces", "TestIntegrationRealData"
        ];
    c = struct("product", num2cell(rows(:, 1)), "folder", num2cell(rows(:, 2)), ...
        "fixed", num2cell(extractBefore(rows(:, 2), "<")), ...
        "owner", num2cell(rows(:, 3)), "usedBy", num2cell(rows(:, 4)));
end
