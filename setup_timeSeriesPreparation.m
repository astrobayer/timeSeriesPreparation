function info = setup_timeSeriesPreparation(options)
%SETUP_TIMESERIESPREPARATION  Install the toolbox: path, saved path, dependency report, data instructions.
%   SYNTAX
%     setup_timeSeriesPreparation()
%     info = setup_timeSeriesPreparation(DataPool = folder)
%     info = setup_timeSeriesPreparation(Save = false, Verbose = false)
%   DESCRIPTION
%     The one setup of this toolbox (docs/DATA_POOL.md section 5; the
%     convention of every astrobayer toolbox, 3.0.0). It
%       1. adds the repository root (the folder holding
%          +timeSeriesPreparation) and examples/ to the MATLAB path and, with
%          Save (the default), writes the path with savepath, so it
%          survives a restart of MATLAB; a savepath that fails (pathdef.m
%          not writable) is a warning, and the path of this session stays
%          set;
%       2. reports the optional dependency gracefoReading (CONCEPT 3.1):
%          whether it resolves, and when not, which repository to clone and
%          which setup to run there. Nothing is fetched or added to the
%          path for it, and a missing optional dependency never fails the
%          setup;
%       3. prints, for every product the realdata tests read
%          (internal.dataCatalogue), the owner whose docs/DATA_POOL.md
%          section 6 says where to download it, the files as downloaded and
%          the folder below a data folder of your choice where they go.
%          With DataPool that folder is inspected and each product marked
%          [ok] or [missing]; without it nothing is looked up.
%     Nothing is downloaded, created or stored: no folder, no preference, no
%     environment variable. Calling it twice is harmless.
%   INPUTS
%     (none)
%   OPTIONS
%     Save            (1,1) logical  [true] Write the path with savepath
%                                           after it is set; false for CI
%                                           and tests.
%     Verbose         (1,1) logical  [true] Print the report.
%     FileID          (1,1) double   [-1]   File identifier from fopen the
%                                           report also goes to; -1 none
%                                           (ci-admin R8, logbook).
%     ShowOnScreen    (1,1) logical  [true] Print the report on screen.
%     DataPool        (1,1) string   [""]   Absolute path of an existing data
%                                           folder to inspect; "" inspects
%                                           none. Neither created nor saved.
%     GracefoReading  (1,1) string   [none] Removed in 3.0.0 (a setup sets
%                                           up no dependency), as TestData,
%                                           Sources and Downloader were in
%                                           2.0.0: passing one is the error
%                                           removedOption.
%   OUTPUTS
%     info  (1,1) struct   -   Fields: root (1,1) string, the repository
%                              root; version (1,1) string, from Contents.m
%                              (internal.toolboxVersion);
%                              gracefoReading (1,1) logical, true when the
%                              optional dependency resolves; saved
%                              (1,1) logical, true when savepath wrote
%                              the path (false with Save = false or when
%                              savepath failed); dataPool (1,1) string, the
%                              folder inspected ("" when none was given);
%                              data (n,1) struct, the rows of dataCatalogue
%                              with the field present (1,1) logical added
%                              (false for every row without a folder).
%   ACCURACY
%     Not applicable, because the function computes no number.
%   ERRORS
%     Input domain:
%       timeSeriesPreparation:setup:removedOption - GracefoReading, TestData,
%           Sources or Downloader was given.
%       timeSeriesPreparation:path:notAbsolute - DataPool is not an absolute
%           path (raised by internal.dataPool, before anything is saved).
%       timeSeriesPreparation:dataPool:noSuchFolder - DataPool is not an
%           existing folder (raised by internal.dataPool, before anything is
%           saved).
%   WARNINGS
%     Path:
%       timeSeriesPreparation:setup:savepath - Save is true and savepath
%           returned a nonzero status or raised an error.
%   EXAMPLE
%     % Toolbox only, for this session; nothing is written.
%     info = setup_timeSeriesPreparation(Verbose = false, Save = false);
%   LIMITATIONS
%     Does not check gracefoReading's version beyond poolFiles (2.2.0), which
%     the realdata tests need to read the pool's archives. Save writes the
%     whole current path, including folders other code added in this
%     session. A product is [ok] when its folder holds a file named as
%     downloaded, not only the days the realdata tests read
%     (docs/DATA_POOL.md section 6 lists those).
%   REFERENCES
%     docs/CONCEPT.md section 3.1; docs/DATA_POOL.md sections 1, 5 and 6.
%   See also runTest_timeSeriesPreparation, timeSeriesPreparation.internal.dataPool, timeSeriesPreparation.internal.poolReport.
%   ---------------------------------------------------------------------
%   timeSeriesPreparation v4.2.0 | 2026-12-11 21:00 (CET, UTC+01:00) | Matthias Weigelt with the help of Claude Opus 5.5 (Anthropic)

    arguments
        options.Save (1,1) logical = true
        options.Verbose (1,1) logical = true
        options.FileID (1,1) double {mustBeInteger} = -1
        options.ShowOnScreen (1,1) logical = true
        options.DataPool (1,1) string = ""
        options.GracefoReading = []
        options.TestData = []
        options.Sources = []
        options.Downloader = []
    end
    say = @(varargin) timeSeriesPreparation.internal.logbook(sprintf(varargin{:}), ...
        options.FileID, options.ShowOnScreen);                 % R8

    for name = ["GracefoReading" "TestData" "Sources" "Downloader"]
        if ~isempty(options.(name))
            error("timeSeriesPreparation:setup:removedOption", ...
                "%s was removed (TestData, Sources, Downloader in 2.0.0, GracefoReading in " + ...
                "3.0.0): the setup downloads nothing and sets up no dependency. Clone " + ...
                "gracefoReading yourself and run setup_gracefoReading there.", name);
        end
    end

    % The folder to inspect is judged before anything is written.
    pool = "";
    if options.DataPool ~= ""
        pool = timeSeriesPreparation.internal.dataPool(DataPool = options.DataPool);
    end

    root = string(fileparts(mfilename("fullpath")));
    addpath(char(root), char(fullfile(root, "examples")));

    info = struct("root", root, "version", timeSeriesPreparation.internal.toolboxVersion(), ...
        "gracefoReading", ~isempty(meta.package.fromName('gracefoReading')), ...
        "saved", false, "dataPool", pool, "data", []);

    if options.Save
        info.saved = writePath();
    end

    [poolText, info.data] = timeSeriesPreparation.internal.poolReport(pool);
    if ~options.Verbose
        return
    end
    if info.saved
        how = "path saved (savepath)";
    else
        how = "path set for this session only";
    end
    say("timeSeriesPreparation v%s at %s, %s\n", info.version, root, how);
    if info.gracefoReading
        say("  gracefoReading (optional): %s\n", ...
            fileparts(fileparts(which("gracefoReading.findGaps"))));
        if isempty(which("gracefoReading.poolFiles"))
            say("  gracefoReading has no poolFiles (before 2.2.0); " + ...
                "the realdata tests cannot read the pool's archives\n");
        end
    else
        say("  gracefoReading (optional): not on the path; the L1B-specific functions " + ...
            "refuse without it\n    clone astrobayer/gracefoReading and run setup_gracefoReading there\n");
    end
    say("%s", poolText);
    say("Try:\n  runTest_timeSeriesPreparation()            %% the fast tests\n" + ...
        "  runTest_timeSeriesPreparation(""deep"", DataPool = ""<absolute folder>"")\n");
end

function saved = writePath()
% savepath, with a failure reported as a warning: the session's path is set
% either way, and a setup must not stop on a read-only pathdef.m.
    try
        status = savepath();
        reason = "status " + status;
    catch err
        status = 1;
        reason = string(err.message);
    end
    saved = status == 0;
    if ~saved
        warning("timeSeriesPreparation:setup:savepath", ...
            "savepath failed (%s); the path is set for this session only.", reason);
    end
end
