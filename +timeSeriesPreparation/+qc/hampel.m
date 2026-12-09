function [mask, info] = hampel(x, options)
%HAMPEL  Robust point-outlier detector: moving median and scaled MAD, per column.
%
%   SYNTAX
%     mask = timeSeriesPreparation.qc.hampel(x)
%     [mask, info] = timeSeriesPreparation.qc.hampel(x, Window = 61, Threshold = 4, MinSigma = 0)
%
%   DESCRIPTION
%     Flags sample i of column j when |x(i,j) - med(i,j)| > t * 1.4826 *
%     MAD(i,j), with med and MAD over a centred window of W samples,
%     truncated at the edges. Median and MAD tolerate up to about half the
%     window contaminated, which is why this, not a moving mean and std,
%     is the first pass on residuals with thruster spikes and twangs.
%     NaN samples are never flagged and never enter the window
%     statistics; a window with fewer than three finite samples, or with
%     a robust sigma of 0 after the MinSigma floor (held or quantised
%     data), flags nothing. A 1 x K row is treated as one channel of K
%     samples; mask and every (K,M) field of info are then K x 1 columns.
%     Ported from NonGravForces.qc 0.12.0 with the numbers unchanged
%     (tests/TestQcEquivalence).
%
%   INPUTS
%     x  (K,M) double   -   K samples of M channels; a 1 x K row is one
%                           channel.
%
%   OPTIONS
%     Window     (1,1) double   [61]  Odd window >= 3 in samples (1 min at
%                                     1 Hz: longer than a CRN-filtered
%                                     impulse, shorter than an orbit).
%     Threshold  (1,1) double   [4]   Multiple of the robust sigma
%                                     (Gaussian false-alarm rate about
%                                     5e-4 per sample with Window 61:
%                                     the window MAD scatters; 6e-5 is
%                                     the rate for a known sigma).
%     MinSigma   (1,1) double   [0]   Floor on the robust sigma, units of
%                                     x. Where the sigma is still 0 (more
%                                     than half the window equal), the
%                                     sample is not flagged and its score
%                                     is NaN.
%
%   OUTPUTS
%     mask  (K,M) logical   -   True = outlier.
%     info  (1,1) struct    -   Fields: median; noiseSigma, the robust
%                               sigma after the MinSigma floor; score
%                               (|x - med|/noiseSigma), all (K,M);
%                               sigma (K,M), deprecated in 2.3.0, removed
%                               in 3.0.0, old name of noiseSigma;
%                               nFlagged (1,M); provenance.
%
%   ACCURACY
%     1.4826 makes the MAD consistent with sigma for Gaussian noise; for
%     1/f accelerometer noise it overestimates sigma by up to about 10 %
%     inside a 61-sample window, which is conservative. For Gaussian
%     noise the false-alarm rate at Threshold 4 and Window 61 is 5.2e-4
%     per sample (Monte Carlo), not the 6e-5 of a known sigma: the
%     61-sample MAD scatters by about 13 %. Impulses wider than Window/2
%     are not outliers here by design; they go to detectImpulses.
%
%   ERRORS
%     Input:
%       timeSeriesPreparation:hampel:inputShape - x is not a real 2-D
%           array.
%       timeSeriesPreparation:hampel:inputWindow - Window is even, below 3
%           or not an integer.
%
%   EXAMPLE
%     % One planted outlier in white noise.
%     x = randn(RandStream("twister", "Seed", 2), 1000, 1); x(500) = 12;
%     mask = timeSeriesPreparation.qc.hampel(x);
%
%   LIMITATIONS
%     O(K W) time per channel. Outliers in runs longer than about half
%     the window are not flagged (the median follows them).
%
%   REFERENCES
%     Hampel, F. R. (1974). The influence curve and its role in robust
%     estimation. J. Am. Stat. Assoc. 69, 383-393. Pearson (2002), cited
%     as the port cites it ("EURASIP JASP"), not re-read.
%
%   See also timeSeriesPreparation.qc.screen, timeSeriesPreparation.qc.detectImpulses, movmedian, movsum.
%
%   ---------------------------------------------------------------------
%   timeSeriesPreparation v2.3.2 | 2026-12-05 14:00 (CET, UTC+01:00) | Matthias Weigelt with the help of Claude Code (Anthropic)

arguments
    x double
    options.Window (1,1) double = 61
    options.Threshold (1,1) double {mustBePositive} = 4
    options.MinSigma (1,1) double {mustBeNonnegative} = 0
end
if ~ismatrix(x) || ~isreal(x)
    error("timeSeriesPreparation:hampel:inputShape", ...
        "x must be a real KxM matrix -> got %s", mat2str(size(x)));
end
W = options.Window;
if W < 3 || mod(W, 2) ~= 1 || W ~= round(W)
    error("timeSeriesPreparation:hampel:inputWindow", ...
        "Window must be an odd integer >= 3 -> got %g", W);
end
madToSigma = 1.4826;                             % MAD -> sigma for Gaussian noise (Hampel 1974)
if isrow(x), x = x(:); end
[K, M] = size(x);
% Implementation (vectorised, X-16; equal bit for bit to the port's
% per-sample loop, tests/TestQcEquivalence): a full, finite window has an
% odd count, so its median is its middle element and movmedian gives it
% without arithmetic. The MAD is one median over the windows, gathered in
% blocks of at most 2^16 elements. Edge windows and windows with NaN take
% median with "omitnan".
halfWidth = (W - 1) / 2;
med = nan(K, M); sig = nan(K, M);
xn = x; xn(~isfinite(xn)) = NaN;                 % Inf never enters a window
xp = [nan(halfWidth, M); xn; nan(halfWidth, M)]; % truncated edges = NaN padding
n = max(1, floor(2^16 / W));                     % windows per block: at most 2^16 elements
idx = (0:W - 1)' + (0:n - 1);                    % W x n; + i0: the windows of samples i0..i0+n-1
for j = 1:M
    cnt = movsum(double(~isnan(xn(:, j))), W);   % finite samples per (truncated) window
    mj = movmedian(xn(:, j), W);                 % full windows: the middle element, as median's
    xj = xp(:, j);
    for i0 = 1:n:K
        iRows = i0:min(K, i0 + n - 1);
        if numel(iRows) == n
            w = xj(idx + i0);                    % column c is the window of sample iRows(c)
        else
            w = xj(idx(:, 1:numel(iRows)) + i0);
        end
        b = find(cnt(iRows) < W);                % edges and windows with NaN: omitnan path
        if ~isempty(b), wb = w(:, b); end
        medRow = mj(iRows).';
        s = madToSigma * median(abs(w - medRow), 1);
        if ~isempty(b)
            mb = median(wb, 1, "omitnan");
            sb = madToSigma * median(abs(wb - mb), 1, "omitnan");
            few = cnt(iRows(b)) < 3;
            mb(few) = NaN; sb(few) = NaN;
            medRow(b) = mb; s(b) = sb;
        end
        med(iRows, j) = medRow; sig(iRows, j) = s;
    end
end
sig = max(sig, options.MinSigma);
score = abs(x - med) ./ sig;
score(sig == 0) = NaN;                           % a zero scale flags nothing (R-003)
mask = score > options.Threshold;                % NaN > t is false
mask(~isfinite(x)) = false;
info.median = med; info.sigma = sig; info.score = score;
info.nFlagged = sum(mask, 1);
info.noiseSigma = sig;
info.provenance = timeSeriesPreparation.internal.provenance("qc.hampel", 'Options', options);
end
