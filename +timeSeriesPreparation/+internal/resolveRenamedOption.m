function value = resolveRenamedOption(newValue, newDefault, oldValue, newName, oldName, identifier)
%RESOLVERENAMEDOPTION  Value of a renamed option, given its deprecated alias.
%
%   SYNTAX
%     value = timeSeriesPreparation.internal.resolveRenamedOption(newValue, newDefault, oldValue, newName, oldName, identifier)
%
%   DESCRIPTION
%     Internal helper of timeSeriesPreparation.spectral. Release 2.3.0
%     renamed several options; the old names stay accepted as deprecated
%     aliases until 3.0.0, without a warning. The old option defaults to
%     [], which marks it as not given. Rules:
%       - old not given: the new option's value;
%       - old given, new at its default or equal to the old: the old
%         option's value;
%       - old given and new given with a different value: error.
%     A new option given explicitly with its default value cannot be told
%     apart from one not given; the old value then wins.
%
%   INPUTS
%     newValue    (1,1) any      -   Value of the new option.
%     newDefault  (1,1) any      -   Default of the new option.
%     oldValue    (1,1) any      -   Value of the deprecated alias, [] if
%                                    not given.
%     newName     (1,1) string   -   Name of the new option, for the
%                                    message.
%     oldName     (1,1) string   -   Name of the alias, for the message.
%     identifier  (1,1) string   -   Identifier of the conflict error,
%                                    <function>:aliasConflict.
%
%   OUTPUTS
%     value  (1,1) any   -   The value to use.
%
%   ACCURACY
%     Not applicable, because the function only selects a value.
%
%   ERRORS
%     (none)
%     The conflict error carries the caller's identifier.
%
%   EXAMPLE
%     % The alias NBootstrap = 200 is used when NBoot keeps its default.
%     % n = timeSeriesPreparation.internal.resolveRenamedOption(1000, 1000, 200, "NBoot", "NBootstrap", ...
%     %     "timeSeriesPreparation:powerSpectrum:aliasConflict")   % 200
%     % Called by the spectral functions.
%
%   LIMITATIONS
%     Values are compared with isequaln, so "hann" equals 'hann'.
%
%   REFERENCES
%     CHANGELOG.md, release 2.3.0 (renamed options).
%
%   See also timeSeriesPreparation.spectral.powerSpectrum, timeSeriesPreparation.spectral.spec2acv.
%
%   ---------------------------------------------------------------------
%   timeSeriesPreparation v2.3.0 | 2026-12-05 14:00 (CET, UTC+01:00) | Matthias Weigelt with the help of Claude Code (Anthropic)

    value = newValue;
    if isempty(oldValue)
        return
    end
    if ~isequaln(newValue, newDefault) && ~isequaln(newValue, oldValue)
        error(identifier, ...
            "%s and its deprecated alias %s were both given, with different " + ...
            "values. Give only %s.", newName, oldName, newName);
    end
    value = oldValue;
end
