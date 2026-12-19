function tf = isLogSpacedGrid(fPositive)
%ISLOGSPACEDGRID  True if the positive frequencies of a grid are about evenly spaced in log(f).
%
%   SYNTAX
%     tf = timeSeriesPreparation.internal.isLogSpacedGrid(fPositive)
%
%   DESCRIPTION
%     Internal helper of timeSeriesPreparation.spectral (spec2acv and
%     synthTimeSeries), which then interpolate the spectrum in log-log
%     space. The grid counts as log-spaced when it has more than 4 points
%     and the steps r = diff(log(fPositive)) vary by less than 20 % of
%     their mean: std(r)/mean(r) < 0.2. The 0.2 is sigtools v1.3.1's
%     empirical choice; it accepts logspace grids with rounding and
%     rejects linear grids, whose log steps fall by a factor of about the
%     number of points. Moved here in 2.3.0 from the two copies, with the
%     expressions unchanged.
%
%   INPUTS
%     fPositive  (M,1) double   Hz   Positive frequencies, ascending.
%
%   OUTPUTS
%     tf  (1,1) logical   -   True if log-spaced.
%
%   ACCURACY
%     Not applicable, because the function only classifies.
%
%   ERRORS
%     (none)
%
%   EXAMPLE
%     % A logspace grid is log-spaced, a linear one is not.
%     % timeSeriesPreparation.internal.isLogSpacedGrid(logspace(-2, 2, 50)')   % true
%     % timeSeriesPreparation.internal.isLogSpacedGrid((1:50)')                % false
%     % Called by the spectral functions.
%
%   LIMITATIONS
%     An unsorted grid gives meaningless steps; the callers sort first or
%     refuse it.
%
%   REFERENCES
%     sigtools v1.3.1 spec2acv and synthTimeSeries (the archive, in docs/dev/inputs to 3.0.1).
%
%   See also timeSeriesPreparation.spectral.spec2acv, timeSeriesPreparation.spectral.synthTimeSeries.
%
%   ---------------------------------------------------------------------
%   timeSeriesPreparation v4.0.2 | 2026-12-05 14:00 (CET, UTC+01:00) | Matthias Weigelt with the help of Claude Code (Anthropic)

    logSteps = diff(log(fPositive));
    tf = numel(fPositive) > 4 && std(logSteps)/mean(logSteps) < 0.2;
end
