function [pool, source] = dataPool(options)
%DATAPOOL  The data pool root: the argument, else DATAPOOL; nothing else is read.
%   SYNTAX
%     pool = timeSeriesPreparation.internal.dataPool()
%     [pool, source] = timeSeriesPreparation.internal.dataPool(DataPool = folder)
%   DESCRIPTION
%     The optional helper of docs/DATA_POOL.md section 1, and the one
%     package function that reads the environment variable DATAPOOL (3.0.0).
%     No function of the toolbox needs the pool; setup_timeSeriesPreparation
%     inspects one it is given and the realdata tests read theirs through
%     here (tests/dataPoolRoot.m). The DataPool argument decides when given,
%     else DATAPOOL; with neither the call refuses. The preference
%     astrobayer/dataPool is neither read nor written (removed in 3.0.0), and
%     neither is READING_DATA_POOL. The root must be an absolute path to a
%     folder that exists: nothing is created.
%   INPUTS
%     (none)
%   OPTIONS
%     DataPool    (1,1) string   [""]       Pool root given by the caller;
%                                           "" to read DATAPOOL.
%   OUTPUTS
%     pool    (1,1) string   -   The pool root, as given (no trailing
%                                separator is added or removed).
%     source  (1,1) string   -   Which setting decided: "argument" or
%                                "DATAPOOL".
%   ACCURACY
%     Not applicable, because the function computes no number.
%   ERRORS
%     Pool location:
%       timeSeriesPreparation:dataPool:notSet - neither the DataPool
%           argument nor DATAPOOL is set.
%       timeSeriesPreparation:dataPool:noSuchFolder - the root is not an
%           existing folder (nothing is created).
%       timeSeriesPreparation:path:notAbsolute - the root is not an
%           absolute path (raised by internal.requireAbsolutePath).
%   EXAMPLE
%     % An explicit pool wins over the environment.
%     [pool, source] = timeSeriesPreparation.internal.dataPool(DataPool = string(tempdir));
%   LIMITATIONS
%     Reads DATAPOOL on every call. No other name is read
%     (READING_DATA_POOL, the preference astrobayer/dataPool, a hard-coded
%     E:\DATAPOOL, other toolboxes' settings).
%   REFERENCES
%     docs/DATA_POOL.md sections 1 and 6.
%   See also setup_timeSeriesPreparation, runTest_timeSeriesPreparation, timeSeriesPreparation.internal.requireAbsolutePath.
%   ---------------------------------------------------------------------
%   timeSeriesPreparation v4.0.0 | 2026-12-11 21:00 (CET, UTC+01:00) | Matthias Weigelt with the help of Claude Opus 5.5 (Anthropic)

    arguments
        options.DataPool (1,1) string = ""
    end

    pool = options.DataPool;
    source = "argument";
    if strlength(pool) == 0
        pool = string(getenv("DATAPOOL"));
        source = "DATAPOOL";
    end
    if strlength(pool) == 0
        error("timeSeriesPreparation:dataPool:notSet", ...
            "The data pool is not set -> pass DataPool = <absolute folder>, or set the " + ...
            "environment variable DATAPOOL (Windows: setx DATAPOOL %s).", "E:\DATAPOOL");
    end
    timeSeriesPreparation.internal.requireAbsolutePath(pool, source);
    if ~isfolder(pool)
        error("timeSeriesPreparation:dataPool:noSuchFolder", ...
            "The data pool %s (from %s) is not an existing folder -> create it and place " + ...
            "the data there; nothing is created by the toolbox.", pool, source);
    end
end
