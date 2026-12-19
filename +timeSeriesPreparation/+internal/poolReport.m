function [reportText, rows] = poolReport(pool)
%POOLREPORT  Which catalogued products are in the data pool, and the message setup prints.
%
%   SYNTAX
%     [reportText, rows] = timeSeriesPreparation.internal.poolReport(pool)
%
%   DESCRIPTION
%     The data block of setup_timeSeriesPreparation (docs/DATA_POOL.md
%     section 5, step 3; plan PLAN_USER_DATA_LEAN_CI section 4, item 3).
%     For every row of timeSeriesPreparation.internal.dataCatalogue it
%     decides present (the product's fixed folder below POOL holds at
%     least one file named like the row's glob, i.e. a file as downloaded:
%     an unpacked day folder of the layout before 2026-12-01 does not
%     count) and writes one entry: [ok] with the folder, or [missing] with
%     the owner whose docs/DATA_POOL.md section 6 says where to download
%     it, the folder below the pool where it goes and the file names as
%     downloaded (kept as they are, archives not unpacked); every entry
%     ends with the realdata tests that read it. With
%     POOL "" (no folder given; 3.0.0: nothing is looked up) the header says
%     how to have a folder inspected, the folders start with <pool>, and
%     every product is reported as missing with where it goes. It reads folders only: nothing
%     is downloaded, created or moved.
%
%   INPUTS
%     pool  (1,1) string   -   The pool root, or "" when none is given.
%
%   OUTPUTS
%     reportText  (1,1) string   -   The message, lines ended by
%                                    newline.
%     rows        (n,1) struct   -   dataCatalogue's rows with present
%                                    (1,1) logical added.
%
%   ACCURACY
%     Not applicable, because the function computes no number.
%
%   ERRORS
%     (none of its own; the arguments block refuses a non-text pool.)
%
%   EXAMPLE
%     [reportText, rows] = timeSeriesPreparation.internal.poolReport("");
%     fprintf("%s", reportText);
%
%   LIMITATIONS
%     A product counts as present when any file named like its glob is
%     below its fixed folder, not only the days the realdata tests read;
%     whether an archive opens is checked by its reader, not here.
%
%   REFERENCES
%     docs/DATA_POOL.md sections 2, 5 and 6.
%
%   See also setup_timeSeriesPreparation, timeSeriesPreparation.internal.dataCatalogue.
%
%   ---------------------------------------------------------------------
%   timeSeriesPreparation v4.0.0 | 2026-12-05 14:00 (CET, UTC+01:00) | Matthias Weigelt with the help of Claude Code (Anthropic)

    arguments
        pool (1,1) string
    end

    rows = timeSeriesPreparation.internal.dataCatalogue();
    if pool == ""
        reportText = "Data (no folder inspected: give setup_timeSeriesPreparation(DataPool = <absolute folder>)" + ...
            " to see what is there)" + newline;
        root = "<pool>";
    else
        reportText = "Data (pool " + pool + ")" + newline;
        root = pool;
    end
    for k = 1:numel(rows)
        rows(k).present = false;
        if pool ~= ""
            folder = fullfile(pool, replace(rows(k).fixed, "/", filesep));
            rows(k).present = isfolder(folder) && ...
                any(~[dir(fullfile(folder, "**", rows(k).glob)).isdir]);
        end
        to = string(fullfile(root, replace(rows(k).folder, "/", filesep)));
        if rows(k).present
            reportText = reportText + sprintf("  [ok]      %s   %s\n", rows(k).product, to);
        else
            reportText = reportText + sprintf("  [missing] %s\n", rows(k).product) + ...
                sprintf("            from  %s, docs/DATA_POOL.md section 6 " + ...
                    "(where, which files)\n", rows(k).owner) + ...
                sprintf("            to    %s\n", to) + ...
                sprintf("            files %s, as downloaded (not unpacked)\n", rows(k).files);
        end
        reportText = reportText + ...
            sprintf("            read  by the realdata tests only: %s\n", rows(k).usedBy);
    end
    rows = rows(:);
end
