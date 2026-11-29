function [pool, source] = dataPool(options)
%DATAPOOL  The data pool root, resolved by the data pool convention (docs/DATA_POOL.md 1).
%
%   SYNTAX
%     pool = timeSeriesPreparation.internal.dataPool()
%     [pool, source] = timeSeriesPreparation.internal.dataPool(DataPool = folder)
%     pool = timeSeriesPreparation.internal.dataPool(Preference = value)
%
%   DESCRIPTION
%     The one place this toolbox decides where the data pool is (the
%     owner's data pool convention of 2026-11-28, docs/DATA_POOL.md section
%     1), for setupTimeSeriesPreparation's check of the pool and for the
%     real-data tests (tests/dataPoolRoot.m). The first of these that is set
%     decides: the DataPool argument; the environment variable DATAPOOL;
%     the MATLAB preference astrobayer/dataPool, which every astrobayer
%     setup writes when it is given DataPool. READING_DATA_POOL, the name
%     this toolbox read before 1.8.0, is honoured for one release as a
%     fallback after those three, with a warning naming DATAPOOL. With none
%     of them set, the call refuses. Whether the folder exists or holds a
%     file is not checked here: a setup creates the product folders it
%     fills, and a reader checks its own file.
%
%   INPUTS
%     (none)
%
%   OPTIONS
%     DataPool    (1,1) string   [""]       Pool root given by the caller;
%                                           "" to resolve it from the
%                                           environment.
%     Preference  (1,1) string   [missing]  Stands in for the preference
%                                           astrobayer/dataPool: missing
%                                           reads the real one; a string is
%                                           taken as its value, "" as not
%                                           set. For tests, which must never
%                                           write the user's matlabprefs.mat
%                                           (2.0.1).
%
%   OUTPUTS
%     pool    (1,1) string   -   The pool root, as given (no trailing
%                                separator is added or removed).
%     source  (1,1) string   -   Which setting decided: "argument",
%                                "DATAPOOL", "preference" or
%                                "READING_DATA_POOL".
%
%   ACCURACY
%     Not applicable, because the function computes no number.
%
%   ERRORS
%     Pool location:
%       timeSeriesPreparation:dataPool:notSet - neither the DataPool
%           argument, DATAPOOL, the preference astrobayer/dataPool nor
%           READING_DATA_POOL is set.
%
%   WARNINGS
%     Pool location:
%       timeSeriesPreparation:dataPool:deprecatedVariable - the pool came
%           from READING_DATA_POOL, which goes after 1.8.0; set DATAPOOL.
%
%   EXAMPLE
%     % An explicit pool wins over every setting of the environment.
%     [pool, source] = timeSeriesPreparation.internal.dataPool(DataPool = tempdir);
%
%   LIMITATIONS
%     Reads the environment and the preference on every call. The other
%     fallbacks of the convention (ORBITINTEGRATION_DATAPOOL, a hard-coded
%     E:\DATAPOOL, other toolboxes' preferences) are not read: this toolbox
%     never used them.
%
%   REFERENCES
%     docs/DATA_POOL.md sections 1 and 6.
%
%   See also setupTimeSeriesPreparation, getpref.
%
%   ---------------------------------------------------------------------
%   timeSeriesPreparation v2.0.1 | 2026-11-29 14:30 (CET, UTC+01:00) | Matthias Weigelt with the help of Claude Code (Anthropic)

    arguments
        options.DataPool (1,1) string = ""
        options.Preference (1,1) string = missing
    end

    pool = options.DataPool;
    source = "argument";
    if strlength(pool) > 0
        return
    end
    pool = string(getenv("DATAPOOL"));
    source = "DATAPOOL";
    if strlength(pool) > 0
        return
    end
    pool = options.Preference;
    if ismissing(pool)
        pool = "";
        if ispref("astrobayer", "dataPool")
            pool = string(getpref("astrobayer", "dataPool"));
        end
    end
    source = "preference";
    if strlength(pool) > 0
        return
    end
    pool = string(getenv("READING_DATA_POOL"));
    source = "READING_DATA_POOL";
    if strlength(pool) > 0
        warning("timeSeriesPreparation:dataPool:deprecatedVariable", ...
            "The data pool came from READING_DATA_POOL (%s), which is read for one " + ...
            "more release only; set DATAPOOL instead (setx DATAPOOL ""%s"").", pool, pool);
        return
    end
    error("timeSeriesPreparation:dataPool:notSet", ...
        "The data pool is not set. Set the environment variable DATAPOOL " + ...
        "(Windows: setx DATAPOOL %s) or pass DataPool = <folder> to " + ...
        "setupTimeSeriesPreparation, which saves it as the preference astrobayer/dataPool.", ...
        "E:\DATAPOOL");
end
