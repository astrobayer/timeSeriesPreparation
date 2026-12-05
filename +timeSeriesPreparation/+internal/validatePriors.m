function priors = validatePriors(priors, emptyTable, idPriors)
%VALIDATEPRIORS  The priors as a qc.eventTable: [] becomes the empty table, anything else is refused.
%
%   SYNTAX
%     priors = timeSeriesPreparation.internal.validatePriors(priors, emptyTable, idPriors)
%
%   DESCRIPTION
%     The Priors check shared by qc.detectImpulses, qc.detectJumps and
%     qc.detectTemplates, moved here in 2.3.0 with its tests unchanged.
%     An empty value becomes emptyTable, which the caller passes as
%     qc.eventTable() (no priors); a value that is not a table with the
%     variables of emptyTable, in its order, is refused with the caller's
%     identifier. The caller passes the empty table because qc (L2) sits
%     above internal (L0), which may not call it (CONCEPT 3.2).
%
%   INPUTS
%     priors      (N,8) table   -   The caller's Priors option, or [].
%     emptyTable  (0,8) table   -   qc.eventTable(), the schema.
%     idPriors    (1,1) string  -   Identifier for a value that is not a
%                                   qc.eventTable.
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
%     % priors = timeSeriesPreparation.internal.validatePriors([], ...
%     %     timeSeriesPreparation.qc.eventTable(), "timeSeriesPreparation:detectJumps:inputPriors");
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
%   timeSeriesPreparation v2.3.1 | 2026-12-05 14:00 (CET, UTC+01:00) | Matthias Weigelt with the help of Claude Code (Anthropic)

if isempty(priors), priors = emptyTable; end
schema = emptyTable.Properties.VariableNames;
if ~istable(priors) || ~isequal(priors.Properties.VariableNames, schema)
    error(idPriors, "Priors must be a qc.eventTable -> build it with qc.eventTable(...)");
end
end
