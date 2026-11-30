classdef TestPoolReport < matlab.unittest.TestCase
%TESTPOOLREPORT  The data block setup prints, with and without a pool, and its catalogue.
%
%   DESCRIPTION
%     timeSeriesPreparation.internal.poolReport writes the data block of
%     setupTimeSeriesPreparation (docs/DATA_POOL.md section 5, step 3; plan
%     PLAN_USER_DATA_LEAN_CI D3): per product of
%     timeSeriesPreparation.internal.dataCatalogue [ok] with its folder, or
%     [missing] with the owner whose section 6 says where to download it,
%     and the folder below the pool. The pools here are temporary folders
%     with planted files; the user's pool is never read. The catalogue and
%     section 6 of docs/DATA_POOL.md are one table in two places, so a
%     mechanical comparison keeps them in step (R1).
%
%   COVERAGE
%     contract    - without a pool: the DATAPOOL hint, every product
%                   [missing] with its owner and <pool> folder; with a pool
%                   holding one product: that one [ok] with its folder, the
%                   others [missing]; the catalogue's rows are those of
%                   docs/DATA_POOL.md section 6 (product, folder, owner).
%     robustness  - a product folder that holds only empty subfolders is
%                   [missing].
%     precision, reference, speed, vectorisation, metamorphic - exempt: a
%                   message, no number.
%
%   ---------------------------------------------------------------------
%   timeSeriesPreparation v2.0.2 | 2026-11-29 13:00 (CET, UTC+01:00) | Matthias Weigelt with the help of Claude Code (Anthropic)

    methods (Test, TestTags = {'contract'})
        function noPoolSaysHowToSetOne(testCase)
            [text, rows] = timeSeriesPreparation.internal.poolReport("");
            testCase.verifyTrue(startsWith(text, "Data (no pool set: setx DATAPOOL <folder>"));
            testCase.verifyFalse(any([rows.present]));
            for r = rows'
                testCase.verifyTrue(contains(text, "[missing] " + r.product), r.product);
                testCase.verifyTrue(contains(text, "from  " + r.owner + ", docs/DATA_POOL.md section 6"));
                testCase.verifyTrue(contains(text, fullfile("<pool>", replace(r.folder, "/", filesep))));
            end
            testCase.verifyEqual(count(text, "[missing]"), numel(rows));
        end

        function poolMarksWhatIsThere(testCase)
            pool = plantedPool(testCase);
            rows = timeSeriesPreparation.internal.dataCatalogue();
            day = fullfile(pool, replace(rows(1).fixed, "/", filesep), "2020", "2020-01-02");
            mkdir(day);
            writelines("planted", fullfile(day, "ACT1B_2020-01-02_C_04.txt"));
            [text, got] = timeSeriesPreparation.internal.poolReport(pool);
            testCase.verifyTrue(startsWith(text, "Data (pool " + pool + ")"));
            testCase.verifyEqual([got.present], [true false(1, numel(rows) - 1)]);
            testCase.verifyTrue(contains(text, "[ok]      " + rows(1).product + "   " + ...
                fullfile(pool, replace(rows(1).folder, "/", filesep))));
            testCase.verifyEqual(count(text, "[missing]"), numel(rows) - 1);
            testCase.verifyEqual(count(text, "[ok]"), 1);
        end

        function catalogueIsDataPoolSectionSix(testCase)
            root = fileparts(fileparts(mfilename("fullpath")));
            doc = readlines(fullfile(root, "docs", "DATA_POOL.md"));
            from = find(startsWith(doc, "## 6."), 1);
            testCase.assertNotEmpty(from, "docs/DATA_POOL.md has no section 6.");
            % The catalogue table: from its "| Product |" header to the
            % first line that is not a table row (section 6 has more tables).
            head = from + find(startsWith(doc(from + 1:end), "| Product |"), 1);
            testCase.assertNotEmpty(head, "Section 6 has no | Product | table.");
            stop = head + find(~startsWith(doc(head + 1:end), "|"), 1) - 1;
            rows = doc(head + 2:stop);
            cells = strtrim(split(extractBetween(rows, 2, strlength(rows) - 1), "|", 2));
            c = timeSeriesPreparation.internal.dataCatalogue();
            testCase.assertEqual(size(cells, 1), numel(c), "rows of section 6 and of the catalogue");
            testCase.verifyEqual(cells(:, 1), [c.product]');
            testCase.verifyEqual(cells(:, 2), "`" + [c.folder]' + "`");
            testCase.verifyEqual(cells(:, 3), [c.owner]');
        end
    end

    methods (Test, TestTags = {'robustness'})
        function emptyFoldersAreMissing(testCase)
            pool = plantedPool(testCase);
            rows = timeSeriesPreparation.internal.dataCatalogue();
            mkdir(fullfile(pool, replace(rows(1).fixed, "/", filesep), "2020", "2020-01-02"));
            [~, got] = timeSeriesPreparation.internal.poolReport(pool);
            testCase.verifyFalse(any([got.present]));
        end
    end
end

function pool = plantedPool(testCase)
    pool = string(testCase.applyFixture( ...
        matlab.unittest.fixtures.TemporaryFolderFixture).Folder);
end
