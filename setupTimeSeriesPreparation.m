function info = setupTimeSeriesPreparation(options)
%SETUPTIMESERIESPREPARATION  Put the toolbox, and optionally gracefoReading, on the path.
%
%   SYNTAX
%     setupTimeSeriesPreparation()
%     info = setupTimeSeriesPreparation(GracefoReading = folder)
%     info = setupTimeSeriesPreparation(Save = false)
%
%   DESCRIPTION
%     Adds the repository root (the folder holding +timeSeriesPreparation)
%     and demos/ to the MATLAB path and reports whether the optional dependency
%     gracefoReading resolves (CONCEPT 3.1). With GracefoReading, that folder
%     is added first; it must hold +gracefoReading. With Save (the default),
%     the path, with every folder added here, is then written with savepath,
%     so it survives a restart of MATLAB; a savepath that fails (pathdef.m
%     not writable) is a warning, not an error, and the path of this session
%     stays set. Nothing else is changed, and calling it twice is harmless.
%
%   INPUTS
%     (none)
%
%   OPTIONS
%     GracefoReading  (1,1) string   [""]   Folder holding +gracefoReading, or
%                                           "" to leave the path as it is.
%     Verbose         (1,1) logical  [true] Print the resolution.
%     Save            (1,1) logical  [true] Write the path with savepath
%                                           after it is set (toolboxInstaller's
%                                           "Save path (savepath)" option).
%
%   OUTPUTS
%     info  (1,1) struct   -   Fields: root (1,1) string, the repository
%                              root; version (1,1) string, from Contents.m;
%                              gracefoReading (1,1) logical, true when the
%                              optional dependency resolves; saved
%                              (1,1) logical, true when savepath wrote
%                              the path (false with Save = false or when
%                              savepath failed).
%
%   ACCURACY
%     Not applicable, because the function computes no number.
%
%   ERRORS
%     Input domain:
%       timeSeriesPreparation:setupTimeSeriesPreparation:noGracefoReading -
%           GracefoReading names a folder that does not hold +gracefoReading.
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
%     Does not check gracefoReading's version. Save writes the whole current
%     path, including folders other code added in this session.
%
%   REFERENCES
%     docs/CONCEPT.md section 3.1.
%
%   See also timeSeriesPreparation.internal.requirePackage, timeSeriesPreparationCiGate.
%
%   ---------------------------------------------------------------------
%   timeSeriesPreparation v1.6.0 | 2026-11-28 20:15 (CET, UTC+01:00) | Matthias Weigelt with the help of Claude Code (Anthropic)

    arguments
        options.GracefoReading (1,1) string = ""
        options.Verbose (1,1) logical = true
        options.Save (1,1) logical = true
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

    head = regexp(fileread(fullfile(root, "+timeSeriesPreparation", "Contents.m")), ...
        "% Version (\d+\.\d+\.\d+)", "tokens", "once");
    info = struct("root", root, "version", string(head{1}), ...
        "gracefoReading", ~isempty(meta.package.fromName('gracefoReading')), ...
        "saved", false);

    if options.Save
        info.saved = writePath();
    end

    if options.Verbose
        fprintf("timeSeriesPreparation v%s at %s\n", info.version, root);
        if info.gracefoReading
            fprintf("  gracefoReading: resolves (%s)\n", ...
                fileparts(fileparts(which("gracefoReading.findGaps"))));
        else
            fprintf("  gracefoReading: not on the path (optional; L1B-specific functions refuse)\n");
        end
        if info.saved
            fprintf("  path saved (savepath)\n");
        end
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
