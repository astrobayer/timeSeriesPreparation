function [series, bandRms, bands] = splitBands(value, step, edges)
%SPLITBANDS  A regular series split into frequency bands that add up to it, and their RMS.
%
%   SYNTAX
%     [series, bandRms, bands] = timeSeriesPreparation.splitBands(value, step, edges)
%
%   DESCRIPTION
%     The discrete Fourier transform of the series, its mean removed, is
%     cut at the edges and each part transformed back:
%         value - mean(value) = sum_b series(:, b),
%     with band b holding the frequencies edges(b) <= f < edges(b + 1);
%     the last band includes its upper edge. The bands are orthogonal, so
%     the squares of bandRms add up to the variance (normalised by N) when
%     the edges cover 0 to the Nyquist frequency. The parts are series
%     again and can be given to repeatability or crossCorrelation: which
%     band holds the noise, and which one a signal.
%
%   INPUTS
%     value  (N,1) double   -    The series on a regular grid, without NaN
%                                (fill gaps first, e.g. with 0 for a few).
%     step   (1,1) double   s    The time step.
%     edges  (1,B+1) double Hz   Band edges, increasing, from >= 0; an edge
%                                beyond the Nyquist frequency is allowed.
%
%   OUTPUTS
%     series   (N,B) double   -    The band-limited series, unit of value.
%     bandRms  (1,B) double   -    Their RMS, unit of value.
%     bands    (B,2) double   Hz   The bands' edges.
%
%   ACCURACY
%     The FFT's rounding: the sum of the bands returns the series to some
%     eps log2(N). The cut is sharp in frequency, so a jump or a gap filled
%     with zeros rings in every band; a line between two DFT frequencies
%     leaks over an edge near it like 1/distance (no taper).
%
%   ERRORS
%     Input:
%       timeSeriesPreparation:splitBands:notFinite - value holds NaN or Inf.
%       timeSeriesPreparation:splitBands:badEdges - fewer than two edges,
%           negative, not finite or not strictly increasing.
%
%   EXAMPLE
%     % KBR range-rate residuals, 5 s: below 1.5 mHz, to 17 mHz, above.
%     v = 1e-7 * randn(RandStream("twister", "Seed", 2), 17280, 1);
%     [s, r] = timeSeriesPreparation.splitBands(v, 5, [0 1.5 17 100] * 1e-3);
%
%   LIMITATIONS
%     One gapless series; no taper, so it is no spectral estimate: for a
%     density use spectral.powerSpectrum.
%
%   REFERENCES
%     docs/CONCEPT.md section 7.
%
%   See also timeSeriesPreparation.repeatability, timeSeriesPreparation.crossCorrelation, timeSeriesPreparation.fill.
%
%   ---------------------------------------------------------------------
%   timeSeriesPreparation v4.2.0 | 2026-12-24 12:45 (CET, UTC+01:00) | Matthias Weigelt with the help of Claude (Anthropic) Opus 5.6

    arguments
        value (:,1) double
        step (1,1) double {mustBePositive, mustBeFinite}
        edges (1,:) double
    end
    if ~all(isfinite(value))
        error("timeSeriesPreparation:splitBands:notFinite", ...
            "value holds NaN or Inf; fill the gaps first.");
    end
    if numel(edges) < 2 || ~all(isfinite(edges)) || edges(1) < 0 || any(diff(edges) <= 0)
        error("timeSeriesPreparation:splitBands:badEdges", ...
            "edges must be at least two finite, non-negative, strictly increasing frequencies.");
    end
    N = numel(value);
    B = numel(edges) - 1;
    X = fft(value - mean(value));
    k = (0:N - 1).';
    f = min(k, N - k) / (N * step);
    series = zeros(N, B);
    for b = 1:B
        in = f >= edges(b) & (f < edges(b + 1) | (b == B & f == edges(b + 1)));
        series(:, b) = ifft(X .* in, "symmetric");
    end
    bandRms = sqrt(mean(series.^2, 1));
    bands = [edges(1:B).', edges(2:B + 1).'];
end
