function varargout = optionSet(target, varargin)
%OPTIONSET  Complete, check and stamp the options of a function.
%
%   SYNTAX
%     targets = timeSeriesPreparation.optionSet()
%     opts    = timeSeriesPreparation.optionSet(target)
%     opts    = timeSeriesPreparation.optionSet(target, partial, Name, Value, ...)
%     T       = timeSeriesPreparation.optionSet(target, "-doc")
%
%   DESCRIPTION
%     The single point of access to the options of every function of the
%     toolbox (the options standard, ci-admin docs/OPTIONS_STANDARD.md). A
%     target has the name of its function (in a subpackage: the name alone,
%     or sub_name where two would collide; a class method Class_method). The
%     result holds every option of the target, with its default where none
%     was given, checked against the target's schema and stamped (opts.meta)
%     with a SHA-256 of the content. Every function completes and checks its
%     options in the same way on entry, so this function is needed only to
%     prepare, inspect, save or reuse them:
%         o = timeSeriesPreparation.optionSet("mask", "RemoveBits", [5 6 7]);
%     What a function takes as data (an Arc, a Config, a table, a function
%     handle) is no option and is not in opts.
%
%   INPUTS
%     target   (1,1) string   -   A target; omitted: the list of targets.
%     partial  (1,1) struct   -   Options given so far, possibly stamped.
%     Name     (1,1) string   -   An option of the target, exact and
%                                 case-sensitive, or a flag: "-doc", "-save"
%                                 file, "-load" file, "-preset" name.
%     Value    (:,:) any      -   Its value.
%
%   OUTPUTS
%     opts     (1,1) struct   -   Every option in the schema's order, and
%                                 .meta: target, schemaVersion, engine,
%                                 level, assumed, hash.
%     targets  (1,:) string   -   The targets.
%     T        (:,6) table    -   Name, Class, Size, Default, Kind,
%                                 Description; printed with no output.
%
%   ACCURACY
%     Not applicable: values are passed on unchanged; a number of another
%     class is converted only when the conversion is exact.
%
%   ERRORS
%     Options:
%       timeSeriesPreparation:options:<kind>, the kinds of the common options
%       engine (unknownTarget, unknownName with the nearest name, badType,
%       badSize, badRange, notAllowed, badValue, badCall, ...); several
%       problems of one call are one error, each a cause (ME.cause{k}).
%
%   EXAMPLE
%     targets = timeSeriesPreparation.optionSet();
%     T = timeSeriesPreparation.optionSet(targets(1), "-doc");
%
%   LIMITATIONS
%     The engine is the common one of the astrobayer toolboxes
%     (private/optionsEngine.m, carried word for word; its version is in
%     opts.meta.engine).
%
%   REFERENCES
%     ci-admin docs/OPTIONS_STANDARD.md, the options standard.
%
%   See also timeSeriesPreparation.Config, timeSeriesPreparation.run.
%
%   ---------------------------------------------------------------------
%   timeSeriesPreparation v4.2.0 | 2026-12-18 23:10 (CET, UTC+01:00) | Matthias Weigelt with the help of Claude Code (Anthropic)

    arguments
        target = ""
    end
    arguments (Repeating)
        varargin
    end
    out = optionsEngine(optionsSchemas(), "timeSeriesPreparation", target, varargin{:});
    if nargout == 0 && istable(out)
        timeSeriesPreparation.internal.logbook(formattedDisplayText(out));   % R8
    else
        varargout{1} = out;
    end
end
