function validateEpoch(t, K, idEpoch, idShape)
%VALIDATEEPOCH  Refuse an Epoch that is not a K x 1 UTC datetime (qc detectors).
%
%   SYNTAX
%     timeSeriesPreparation.internal.validateEpoch(t, K, idEpoch, idShape)
%
%   DESCRIPTION
%     The Epoch check shared by qc.detectImpulses, qc.detectJumps and
%     qc.detectTemplates, moved here in 2.3.0 with its tests unchanged:
%     t must be a non-empty datetime (else idEpoch), of size K x 1 (else
%     idShape), with TimeZone "UTC" (else idEpoch). The caller passes its
%     own identifiers, so each detector keeps raising and documenting
%     its own.
%
%   INPUTS
%     t        (K,1) datetime   -   Sample epochs as given by the caller.
%     K        (1,1) double     -   Number of samples of r.
%     idEpoch  (1,1) string     -   Identifier for a missing, non-datetime
%                                   or non-UTC Epoch.
%     idShape  (1,1) string     -   Identifier for a wrong size.
%
%   OUTPUTS
%     (none)
%
%   ACCURACY
%     Not applicable, because the function computes no number.
%
%   ERRORS
%     Input:
%       idEpoch and idShape, the caller's identifiers (documented there).
%
%   EXAMPLE
%     % Called by the qc detectors.
%     % timeSeriesPreparation.internal.validateEpoch(t, size(r, 1), "timeSeriesPreparation:detectJumps:inputEpoch", ...
%     %     "timeSeriesPreparation:detectJumps:inputShape");
%
%   LIMITATIONS
%     Checks class, size and time zone only; the spacing is the caller's.
%
%   REFERENCES
%     (none)
%
%   See also timeSeriesPreparation.qc.detectImpulses, timeSeriesPreparation.qc.detectJumps, timeSeriesPreparation.qc.detectTemplates.
%
%   ---------------------------------------------------------------------
%   timeSeriesPreparation v3.0.2 | 2026-12-05 14:00 (CET, UTC+01:00) | Matthias Weigelt with the help of Claude Code (Anthropic)

if isempty(t) || ~isdatetime(t)
    error(idEpoch, "'Epoch' (K x 1 datetime, UTC) is required -> pass the sample " + ...
        "epochs of r, e.g. Epoch = timeSeriesPreparation.gpsnsToUtc(arc.t)");
end
if ~isequal(size(t), [K 1])
    error(idShape, "Epoch must be K x 1 = %d x 1 -> got %s", K, mat2str(size(t)));
end
if isempty(t.TimeZone) || ~strcmp(t.TimeZone, 'UTC')
    error(idEpoch, "Epoch must carry TimeZone UTC -> set t.TimeZone = 'UTC'");
end
end
