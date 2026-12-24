function out = crossCorrelation(tA, a, tB, b, lags, varargin)
%CROSSCORRELATION  Correlation of two series over their common epochs, for a list of lags.
%
%   SYNTAX
%     out = timeSeriesPreparation.crossCorrelation(tA, a, tB, b, lags)
%     out = timeSeriesPreparation.crossCorrelation(tA, a, tB, b, lags, Tolerance = 1e-3, MinPairs = 10)
%
%   DESCRIPTION
%     For every lag L the samples a(t) and b(t + L) are paired and their
%     Pearson correlation taken. Epochs are matched to Tolerance, nothing
%     is interpolated, and a NaN drops its pair. A positive lag at the
%     maximum means that b follows a by that time.
%     Use: do two instruments, or the two satellites of a pair, share an
%     error? Independent noise has the expectation 0. A maximum at lag 0
%     says the error acts at one time (reference frame, GNSS orbits and
%     clocks), one at the time of flight between the satellites that it
%     acts at one place (gravity field).
%     This is the raw correlation. For the significance of a driver's
%     correlation with a coloured residual use correlate, which whitens
%     both and states confidence intervals.
%
%   INPUTS
%     tA    (N,1) double   s   Epochs of a, strictly increasing.
%     a     (N,1) double   -   First series; NaN = missing.
%     tB    (M,1) double   s   Epochs of b, strictly increasing.
%     b     (M,1) double   -   Second series; NaN = missing.
%     lags  (1,L) double   s   The lags.
%
%   OPTIONS
%     Tolerance  (1,1) double   [1e-3]   Largest distance of two epochs
%                                        taken as one, in s.
%     MinPairs   (1,1) double   [10]     Pairs a lag needs; below, NaN.
%
%   OUTPUTS
%     out  (1,1) struct   -   Fields: lags (1,L) s; r (1,L), the
%                             correlation; n (1,L), the pairs; rMax and
%                             lagMax, the largest r and its lag (NaN when
%                             no lag has enough pairs).
%
%   ACCURACY
%     corrcoef of the pairs. No confidence interval: coloured series have
%     far fewer independent samples than n.
%
%   ERRORS
%     Input:
%       timeSeriesPreparation:crossCorrelation:sizeMismatch - a series and
%           its epochs differ in length.
%       timeSeriesPreparation:crossCorrelation:notIncreasing - epochs are
%           not strictly increasing.
%
%   EXAMPLE
%     % A series and its copy 60 s later.
%     t = (0:30:86370)';
%     x = filter(1, [1 -0.9], randn(RandStream("twister", "Seed", 6), numel(t), 1));
%     out = timeSeriesPreparation.crossCorrelation(t, x, t + 60, x, -120:30:120);
%
%   LIMITATIONS
%     No interpolation: series on grids that do not coincide within
%     Tolerance give no pairs. n overstates the evidence for coloured
%     series.
%
%   REFERENCES
%     docs/CONCEPT.md section 7.
%
%   See also timeSeriesPreparation.correlate, timeSeriesPreparation.checkAlignment, timeSeriesPreparation.repeatability.
%
%   ---------------------------------------------------------------------
%   timeSeriesPreparation v4.2.0 | 2026-12-24 12:45 (CET, UTC+01:00) | Matthias Weigelt with the help of Claude (Anthropic) Opus 5.6

    arguments
        tA (:,1) double
        a (:,1) double
        tB (:,1) double
        b (:,1) double
        lags (1,:) double {mustBeFinite}
    end
    arguments (Repeating)
        varargin
    end
    options = timeSeriesPreparation.internal.optionsEntry( ...
        "crossCorrelation", string.empty, varargin);
    if numel(tA) ~= numel(a) || numel(tB) ~= numel(b)
        error("timeSeriesPreparation:crossCorrelation:sizeMismatch", ...
            "Every series needs one epoch per sample.");
    end
    if any(~(diff(tA) > 0)) || any(~(diff(tB) > 0))
        error("timeSeriesPreparation:crossCorrelation:notIncreasing", ...
            "The epochs must be strictly increasing.");
    end
    [r, n] = deal(nan(1, numel(lags)), zeros(1, numel(lags)));
    for k = 1:numel(lags)
        if numel(tB) < 2 || isempty(tA), break, end
        j = interp1(tB, (1:numel(tB)).', tA + lags(k), "nearest", "extrap");
        j = min(max(j, 1), numel(tB));
        pair = abs(tB(j) - tA - lags(k)) <= options.Tolerance;
        x = a(pair);
        y = b(j(pair));
        ok = isfinite(x) & isfinite(y);
        n(k) = nnz(ok);
        if n(k) >= options.MinPairs
            c = corrcoef(x(ok), y(ok));
            r(k) = c(1, 2);
        end
    end
    out = struct("lags", lags, "r", r, "n", n, "rMax", NaN, "lagMax", NaN);
    if any(isfinite(r))
        [out.rMax, k] = max(r);
        out.lagMax = lags(k);
    end
end
