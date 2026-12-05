function info = setupTimeSeriesPreparation(options)
%SETUPTIMESERIESPREPARATION  Install the toolbox: path, saved path, and the data pool check.
%
%   SYNTAX
%     setupTimeSeriesPreparation()
%     info = setupTimeSeriesPreparation(GracefoReading = folder)
%     info = setupTimeSeriesPreparation(DataPool = folder)
%     info = setupTimeSeriesPreparation(Save = false, Verbose = false)
%
%   DESCRIPTION
%     Does the whole installation of this toolbox (docs/DATA_POOL.md section
%     5). It adds the repository root (the folder holding
%     +timeSeriesPreparation) and demos/ to the MATLAB path and reports
%     whether the optional dependency gracefoReading resolves (CONCEPT 3.1).
%     With GracefoReading, that folder is added first; it must hold
%     +gracefoReading. With Save (the default), the path, with every folder
%     added here, is then written with savepath, so it survives a restart
%     of MATLAB; a savepath that fails (pathdef.m not writable) is a
%     warning, not an error, and the path of this session stays set.
%     With DataPool, that folder becomes the data pool of every astrobayer
%     toolbox: it is saved as the preference astrobayer/dataPool.
%     Last, it checks the pool: for every product of timeSeriesPreparation.
%     internal.dataCatalogue it prints [ok] or [missing], the folder below
%     the pool where it goes, the file names as downloaded (archives stay
%     packed, docs/DATA_POOL.md section 2), and the owner whose
%     docs/DATA_POOL.md section 6 says where to download it. Without a pool
%     it prints how to set DATAPOOL. Nothing is downloaded (2.0.0), and
%     missing data never make it fail: only the realdata tests read them.
%     Calling it twice is harmless.
%
%   INPUTS
%     (none)
%
%   OPTIONS
%     GracefoReading  (1,1) string   [""]   Folder holding +gracefoReading, or
%                                           "" to leave the path as it is.
%     Verbose         (1,1) logical  [true] Print what was done and the
%                                           data pool check.
%     Save            (1,1) logical  [true] Write the path with savepath
%                                           after it is set.
%     DataPool        (1,1) string   [""]   Data pool root, saved as the
%                                           preference astrobayer/dataPool;
%                                           "" resolves it (DATAPOOL, then
%                                           the preference).
%     TestData        (1,1) logical  [none] Removed in 2.0.0, as are Sources
%                                           and Downloader: passing one is
%                                           the error removedOption.
%
%   OUTPUTS
%     info  (1,1) struct   -   Fields: root (1,1) string, the repository
%                              root; version (1,1) string, from Contents.m
%                              (internal.toolboxVersion);
%                              gracefoReading (1,1) logical, true when the
%                              optional dependency resolves; saved
%                              (1,1) logical, true when savepath wrote
%                              the path (false with Save = false or when
%                              savepath failed); dataPool (1,1) string, the
%                              pool checked ("" when none is set); data
%                              (n,1) struct, the rows of dataCatalogue with
%                              the field present (1,1) logical added (false
%                              for every row without a pool).
%
%   ACCURACY
%     Not applicable, because the function computes no number.
%
%   ERRORS
%     Input domain:
%       timeSeriesPreparation:setupTimeSeriesPreparation:noGracefoReading -
%           GracefoReading names a folder that does not hold +gracefoReading.
%       timeSeriesPreparation:setupTimeSeriesPreparation:removedOption -
%           TestData, Sources or Downloader was given; setup downloads
%           nothing since 2.0.0 (plan PLAN_USER_DATA_LEAN_CI, 2026-11-29).
%
%   WARNINGS
%     Path:
%       timeSeriesPreparation:setupTimeSeriesPreparation:savepath - Save is
%           true and savepath returned a nonzero status or raised an error.
%
%   EXAMPLE
%     % Toolbox only, for this session; gracefoReading is resolved if it is
%     % already on the path. Without Save = false the path is also saved.
%     info = setupTimeSeriesPreparation(Verbose = false, Save = false);
%
%   LIMITATIONS
%     Does not check gracefoReading's version; it says when gracefoReading
%     lacks poolFiles (before 2.2.0), which the realdata tests need to read
%     the pool's archives. Save writes the whole current path, including
%     folders other code added in this session. A product is [ok] when its
%     folder holds a file named as downloaded, not only the days the
%     realdata tests read (docs/DATA_POOL.md section 6 lists those).
%     Unpacked day folders of the layout before 2.1.0 are not read and do
%     not count: put the downloaded archives back (docs/DATA_POOL.md
%     section 3).
%
%   REFERENCES
%     docs/CONCEPT.md section 3.1; docs/DATA_POOL.md sections 1, 5 and 6.
%
%   See also timeSeriesPreparation.internal.dataPool, timeSeriesPreparation.internal.poolReport, timeSeriesPreparationCiGate.
%
%   ---------------------------------------------------------------------
%   timeSeriesPreparation v2.3.1 | 2026-12-05 14:00 (CET, UTC+01:00) | Matthias Weigelt with the help of Claude Code (Anthropic)

    arguments
        options.GracefoReading (1,1) string = ""
        options.Verbose (1,1) logical = true
        options.Save (1,1) logical = true
        options.DataPool (1,1) string = ""
        options.TestData = []
        options.Sources = []
        options.Downloader = []
    end

    for name = ["TestData" "Sources" "Downloader"]
        if ~isempty(options.(name))
            error("timeSeriesPreparation:setupTimeSeriesPreparation:removedOption", ...
                "%s was removed in 2.0.0: setup downloads nothing any more " + ...
                "(PLAN_USER_DATA_LEAN_CI, 2026-11-29). Place the data in the pool " + ...
                "yourself; setup prints where each product goes.", name);
        end
    end

    root = string(fileparts(mfilename("fullpath")));
    if options.GracefoReading ~= ""
        if ~isfolder(fullfile(options.GracefoReading, "+gracefoReading"))
            error("timeSeriesPreparation:setupTimeSeriesPreparation:noGracefoReading", ...
                "%s does not hold +gracefoReading.", options.GracefoReading);
        end
        addpath(char(options.GracefoReading));
    end
    addpath(char(root), char(fullfile(root, "demos")));

    info = struct("root", root, "version", timeSeriesPreparation.internal.toolboxVersion(), ...
        "gracefoReading", ~isempty(meta.package.fromName('gracefoReading')), ...
        "saved", false, "dataPool", "", "data", []);

    if options.Save
        info.saved = writePath();
    end

    if options.Verbose
        fprintf("timeSeriesPreparation v%s at %s\n", info.version, root);
        if info.gracefoReading
            fprintf("  gracefoReading: resolves (%s)\n", ...
                fileparts(fileparts(which("gracefoReading.findGaps"))));
            if isempty(which("gracefoReading.poolFiles"))
                fprintf("  gracefoReading: no poolFiles (before 2.2.0); " + ...
                    "the realdata tests cannot read the pool's archives\n");
            end
        else
            fprintf("  gracefoReading: not on the path " + ...
                "(optional; L1B-specific functions refuse)\n");
        end
        if info.saved
            fprintf("  path saved (savepath)\n");
        end
    end

    if options.DataPool ~= ""
        setpref("astrobayer", "dataPool", char(options.DataPool));
        if options.Verbose
            fprintf("  data pool: %s (saved as the preference astrobayer/dataPool)\n", ...
                options.DataPool);
        end
    end

    try
        info.dataPool = timeSeriesPreparation.internal.dataPool(DataPool = options.DataPool);
    catch err
        if err.identifier ~= "timeSeriesPreparation:dataPool:notSet"
            rethrow(err);
        end
    end
    [poolText, info.data] = timeSeriesPreparation.internal.poolReport(info.dataPool);
    if options.Verbose
        fprintf("%s", poolText);
    end
end

function saved = writePath()
% savepath, with a failure reported as a warning: the session's path is set
% either way, and an installer must not stop on a read-only pathdef.m.
    try
        status = savepath();
        reason = "status " + status;
    catch err
        status = 1;
        reason = string(err.message);
    end
    saved = status == 0;
    if ~saved
        warning("timeSeriesPreparation:setupTimeSeriesPreparation:savepath", ...
            "savepath failed (%s); the path is set for this session only.", reason);
    end
end
