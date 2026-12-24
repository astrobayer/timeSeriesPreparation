function f = resolveFilePath(p, what)
%RESOLVEFILEPATH  The file to read: an absolute path as given, or a bare name found on the MATLAB path.
%
%   SYNTAX
%     f = timeSeriesPreparation.internal.resolveFilePath(p, what)
%
%   DESCRIPTION
%     Rule 4 of docs/DATA_POOL.md section 1 for a file a function READS
%     (the owner, 2026-12-11: "A filename on the Matlab path shall be
%     fine"). An absolute path (internal.requireAbsolutePath's test) is
%     returned as given. A BARE file name - no "/", "\", ":", "~", "*" or
%     "?", not "." or ".." - that which() finds as a file on the MATLAB
%     path, the current folder included (MATLAB searches it first), is
%     returned as the full path which() names, so the reader works on that
%     one file from then on. Anything else - a name with a folder part, a
%     bare name which() does not find, "" - is refused as not absolute.
%     Folders and files a function writes stay absolute only.
%
%   INPUTS
%     p     (1,1) string   -   The file name as the caller gave it.
%     what  (1,1) string   -   The caller's name for it, for the message.
%
%   OUTPUTS
%     f  (1,1) string   -   The absolute path of the file.
%
%   ACCURACY
%     Not applicable, because the function computes no number.
%
%   ERRORS
%     Path:
%       timeSeriesPreparation:path:notAbsolute - p is neither absolute nor
%           a bare file name which() finds (raised by
%           internal.requireAbsolutePath).
%
%   EXAMPLE
%     % A file on the MATLAB path by its bare name, as its full path.
%     f = timeSeriesPreparation.internal.resolveFilePath("Contents.m", "file");
%
%   LIMITATIONS
%     which() returns the first file of that name in MATLAB's search order;
%     a later change of the path or the current folder does not move a
%     path already returned. Whether an absolute path exists is the
%     caller's question.
%
%   REFERENCES
%     docs/DATA_POOL.md section 1, as amended on 2026-12-11.
%
%   See also timeSeriesPreparation.internal.requireAbsolutePath, timeSeriesPreparation.readNetcdf.
%
%   ---------------------------------------------------------------------
%   timeSeriesPreparation v4.2.0 | 2026-12-11 21:00 (CET, UTC+01:00) | Matthias Weigelt with the help of Claude Opus 5.5 (Anthropic)

    arguments
        p (1,1) string
        what (1,1) string
    end

    f = p;
    isBare = ~ismissing(p) && strlength(p) > 0 && ~any(p == [".", ".."]) && ...
        isempty(regexp(char(p), '[/\\:~*?]', 'once'));
    if isBare
        found = string(which(char(p)));
        if strlength(found) > 0 && isfile(found)
            f = found;
            return
        end
    end
    timeSeriesPreparation.internal.requireAbsolutePath(f, what);
end
