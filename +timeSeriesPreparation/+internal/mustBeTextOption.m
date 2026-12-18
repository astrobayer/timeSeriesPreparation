function mustBeTextOption(value, allowed, identifier)
%MUSTBETEXTOPTION  Validate a text option against its allowed values, in any letter case.
%
%   SYNTAX
%     timeSeriesPreparation.internal.mustBeTextOption(value, allowed, identifier)
%
%   DESCRIPTION
%     Internal helper of timeSeriesPreparation.spectral: the one validator of
%     the text options of the package (arguments blocks of arma2acv,
%     arma2psd, powerSpectrum, psd2arma, spec2acv and synthTimeSeries).
%     value passes if it is empty (a deprecated alias that was not given)
%     or a text scalar equal to one of allowed in any letter case, as
%     sigtools v1.3.1's strcmpi tests. Otherwise it raises identifier, the
%     caller's <function>:badOption, which the caller documents. The caller
%     converts the value to lower case before using it. Added in 2.3.0 in
%     place of four local copies, so that every function applies one rule.
%
%   INPUTS
%     value       (1,1) string   -   Option value as given, or [].
%     allowed     (1,K) string   -   Allowed values, lower case.
%     identifier  (1,1) string   -   Identifier of the error to raise.
%
%   OUTPUTS
%     (none)
%
%   ACCURACY
%     Not applicable, because the function only validates.
%
%   ERRORS
%     (none)
%     The error raised carries the caller's identifier.
%
%   EXAMPLE
%     % Accepts "One" for the allowed values "one" and "two".
%     % timeSeriesPreparation.internal.mustBeTextOption("One", ["one" "two"], "timeSeriesPreparation:arma2psd:badOption")
%     % Called by the spectral functions.
%
%   LIMITATIONS
%     Whitespace is not trimmed.
%
%   REFERENCES
%     docs/CONCEPT.md 9 (validation in one arguments block).
%
%   See also timeSeriesPreparation.spectral.arma2psd, timeSeriesPreparation.spectral.spec2acv.
%
%   ---------------------------------------------------------------------
%   timeSeriesPreparation v4.0.0 | 2026-12-05 14:00 (CET, UTC+01:00) | Matthias Weigelt with the help of Claude Code (Anthropic)

    if isempty(value)
        return
    end
    if ~((ischar(value) && isrow(value)) || (isstring(value) && isscalar(value))) ...
            || ~any(strcmpi(value, allowed))
        error(identifier, "Value must be one of: %s (any letter case).", ...
            strjoin(allowed, ", "));
    end
end
