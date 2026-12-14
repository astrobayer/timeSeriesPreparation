function requireAbsolutePath(p, what)
%REQUIREABSOLUTEPATH  Refuse a folder, or a file to write, that is not named by its absolute path.
%
%   SYNTAX
%     timeSeriesPreparation.internal.requireAbsolutePath(p, what)
%
%   DESCRIPTION
%     Rule 4 of docs/DATA_POOL.md section 1 for FOLDERS and for files a
%     function WRITES (3.0.0): the path must be absolute, so that what is
%     read or written never depends on the current folder. Absolute is a
%     drive root ("E:\x", "e:/x"), a UNC share ("\\server\share") or the
%     root ("/data"). Everything else - "x", "data/x", ".\x", "E:x" (that
%     drive's current folder), "~/x" (not expanded by MATLAB on Windows)
%     and "" - is refused. A file a function READS may also be a bare name
%     on the MATLAB path: see internal.resolveFilePath. Judged by form;
%     nothing is looked up on disk.
%
%   INPUTS
%     p     (1,1) string   -   The path to judge.
%     what  (1,1) string   -   The caller's name for it, for the message
%                              (e.g. "DataPool", "ExportTo").
%
%   OUTPUTS
%     (none)
%
%   ACCURACY
%     Not applicable, because the function computes no number.
%
%   ERRORS
%     Path:
%       timeSeriesPreparation:path:notAbsolute - p is not an absolute
%           path.
%
%   EXAMPLE
%     % An absolute folder passes silently.
%     timeSeriesPreparation.internal.requireAbsolutePath(string(tempdir), "DataPool");
%
%   LIMITATIONS
%     Both separators count on every platform, so a Windows path is judged
%     the same on Linux; whether the path exists is the caller's question.
%
%   REFERENCES
%     docs/DATA_POOL.md section 1 (the convention of every astrobayer
%     toolbox, the owner's ruling of 2026-12-11).
%
%   See also timeSeriesPreparation.internal.resolveFilePath, timeSeriesPreparation.internal.dataPool.
%
%   ---------------------------------------------------------------------
%   timeSeriesPreparation v3.0.2 | 2026-12-11 21:00 (CET, UTC+01:00) | Matthias Weigelt with the help of Claude Opus 5.5 (Anthropic)

    arguments
        p (1,1) string
        what (1,1) string
    end

    if ismissing(p) || isempty(regexp(char(p), '^([A-Za-z]:[\\/]|[\\/])', 'once'))
        error("timeSeriesPreparation:path:notAbsolute", ...
            "%s ""%s"" is not an absolute path -> give it as fullfile(<absolute folder>, ...); " + ...
            "nothing is resolved against the current folder (docs/DATA_POOL.md section 1).", ...
            what, p);
    end
end
