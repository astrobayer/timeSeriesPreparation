function priors = validatePriors(priors, idPriors)
%VALIDATEPRIORS  The priors as a qc.eventTable: [] becomes the empty table, anything else is refused.
%
%   SYNTAX
%     priors = timeSeriesPreparation.internal.validatePriors(priors, idPriors)
%
%   DESCRIPTION
%     The Priors check shared by qc.detectImpulses, qc.detectJumps and
%     qc.detectTemplates, moved here in 2.3.0 with its tests unchanged.
%     An empty value becomes qc.eventTable() (no priors); a value that is
%     not a table with the variables of qc.eventTable, in its order, is
%     refused with the caller's identifier.
%
%   INPUTS
%     priors    (N,8) table    -   The caller's Priors option, or [].
%     idPriors  (1,1) string   -   Identifier for a value that is not a
%                                  qc.eventTable.
%
%   OUTPUTS
%     priors  (N,8) table   -   A qc.eventTable, possibly empty.
%
%   ACCURACY
%     Not applicable, because the function computes no number.
%
%   ERRORS
%     Input:
%       idPriors, the caller's identifier (documented there).
%
%   EXAMPLE
%     % Called by the qc detectors.
%     % priors = timeSeriesPreparation.internal.validatePriors([], "timeSeriesPreparation:detectJumps:inputPriors");
%
%   LIMITATIONS
%     The schema is compared by variable names only; the columns were
%     checked when the table was built by qc.eventTable.
%
%   REFERENCES
%     (none)
%
%   See also timeSeriesPreparation.qc.eventTable.
%
%   ---------------------------------------------------------------------
%   timeSeriesPreparation v2.3.0 | 2026-12-05 14:00 (CET, UTC+01:00) | Matthias Weigelt with the help of Claude Code (Anthropic)

if isempty(priors), priors = timeSeriesPreparation.qc.eventTable(); end
schema = timeSeriesPreparation.qc.eventTable().Properties.VariableNames;
if ~istable(priors) || ~isequal(priors.Properties.VariableNames, schema)
    error(idPriors, "Priors must be a qc.eventTable -> build it with qc.eventTable(...)");
end
end
