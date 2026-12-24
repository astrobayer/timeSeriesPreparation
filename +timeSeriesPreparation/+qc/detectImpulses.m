function [events, info] = detectImpulses(r, varargin)
%DETECTIMPULSES  Matched-filter detection of pulses of a known shape in whitened residuals; thruster priors are assigned first.
%
%   SYNTAX
%     [events, info] = timeSeriesPreparation.qc.detectImpulses(r, Epoch = t, Response = h)
%     [events, info] = timeSeriesPreparation.qc.detectImpulses(r, Epoch = t, Response = h, Priors = thr, Threshold = 5, PriorWindow_s = 5)
%
%   DESCRIPTION
%     Each channel is correlated with the zero-mean, unit-norm template
%     hUnit = hCentred/|hCentred|, hCentred = h - mean(h) (L samples, the
%     pulse starting at its first sample): c(t) = sum_i r(t+i-1) hUnit(i),
%     score = c/sigma_c, with sigma_c the robust (1.4826 MAD) scale of c
%     over its evaluable samples (not over the L-1 forced zeros at the
%     end). The zero-mean template is blind to an offset or a level jump
%     inside the window; only a step's edge can register, once at most.
%     The last L-1 samples are not evaluable. Local maxima of |score|
%     above Threshold, at least L samples apart (the strongest wins), are
%     pulses with amplitude a = c/templateGain, templateGain = hUnit.h,
%     sigma_a = sigma_c/templateGain, tStart at the peak and tEnd L-1
%     samples later. A pulse within PriorWindow_s of a prior row (e.g.
%     THR1B firings) takes the prior's source and confidence 1; the others
%     are "unassigned" with confidence erf(|score|/sqrt(2)). NaN and Inf
%     samples count as zero in the correlation and are reported in
%     nanCount. A channel whose sigma_c is 0 or undefined (more than half
%     of c equal, or no evaluable sample) has NaN scores and no pulse;
%     the function warns (zeroScale) instead of returning nothing
%     silently.
%     Ported from NonGravForces.qc 0.12.0 with the numbers unchanged
%     (tests/TestQcEquivalence).
%
%   INPUTS
%     r  (K,M) double   -   Whitened residuals (qc.residuals), M = 1 (axis
%                           "all") or 3 (x, y, z).
%
%   OPTIONS
%     Epoch          (K,1) datetime   [required]  Sample epochs, UTC
%                                                 datetime; no default.
%                                                 From an Arc: Epoch =
%                                                 timeSeriesPreparation.gpsnsToUtc(arc.t).
%     Response       (L,1) double     [required]  Pulse template, 2 <= L
%                                                 <= K, finite, not
%                                                 constant; no default
%                                                 (no shape is assumed).
%     Priors         (N,8) table      []          qc.eventTable rows to
%                                                 assign; [] = none.
%     Threshold      (1,1) double     [5]         On |score|, in sigma
%                                                 (Gaussian false alarm
%                                                 6e-7 per sample).
%     PriorWindow_s  (1,1) double     [5]         Assignment window
%                                                 around a prior epoch, s.
%
%   OUTPUTS
%     events  (N,8) table    -   qc.eventTable rows of class "impulse",
%                                sorted by tStart.
%     info    (1,1) struct   -   Fields: score, amplitude (K,M);
%                                noiseSigma (1,M), sigma_c per channel;
%                                sigmaCorr (1,M), deprecated in 2.3.0,
%                                removed in 3.0.0, old name of
%                                noiseSigma; nanCount (1,M); templateGain
%                                (hUnit.h); templateLength;
%                                unmatchedPriors (rows of Priors without
%                                a detection); provenance.
%
%   ACCURACY
%     Planted pulses are recovered to +-1 sample and their amplitude to
%     3 sigma_a above Threshold (measured in the ported tests). Two pulses
%     closer than L samples merge into the stronger one. A template that
%     does not match the true shape lowers the score by the cosine between
%     the shapes, never raises it.
%
%   ERRORS
%     Input:
%       timeSeriesPreparation:detectImpulses:inputShape - r is not Kx1 or
%           Kx3, or Epoch is not Kx1.
%       timeSeriesPreparation:detectImpulses:inputEpoch - Epoch is missing,
%           not a datetime, or not UTC.
%       timeSeriesPreparation:detectImpulses:inputResponse - Response is
%           missing, shorter than 2, longer than K, not finite or constant.
%       timeSeriesPreparation:detectImpulses:inputPriors - Priors is not a
%           qc.eventTable.
%       timeSeriesPreparation:detectImpulses:inputRange - Threshold or
%           PriorWindow_s is not positive.
%
%   WARNINGS
%     Data:
%       timeSeriesPreparation:detectImpulses:zeroScale - the robust scale
%           of the filter output of a channel is 0 or undefined; its
%           scores are NaN and it yields no pulse.
%
%   EXAMPLE
%     % One raised-cosine pulse of 8 sigma in white noise.
%     x = 1e-9 * randn(RandStream("twister", "Seed", 3), 3000, 1);
%     h = sin(pi * (0:29)' / 30).^2; x(1000:1029) = x(1000:1029) + 8e-9 * h;
%     t = datetime(2020, 1, 1, "TimeZone", "UTC") + seconds((0:2999)');
%     events = timeSeriesPreparation.qc.detectImpulses(x, Epoch = t, Response = h);
%
%   LIMITATIONS
%     Pulses shorter than the template are unresolvable in L1B. The
%     template is the caller's; the CRN impulse response is crnKernel's.
%
%   REFERENCES
%     Turin, G. L. (1960). An introduction to matched filters. IRE Trans.
%     Inf. Theory 6, 311-329. Bandikova, T. et al. (2019) and Meyer, U. et
%     al. (2012), cited as the port cites them, not re-read.
%
%   See also timeSeriesPreparation.qc.residuals, timeSeriesPreparation.qc.eventTable, timeSeriesPreparation.qc.screen, timeSeriesPreparation.crnKernel, timeSeriesPreparation.gpsnsToUtc.
%
%   ---------------------------------------------------------------------
%   timeSeriesPreparation v4.2.0 | 2026-12-05 14:00 (CET, UTC+01:00) | Matthias Weigelt with the help of Claude Code (Anthropic)

arguments
    r double
end
arguments (Repeating)
    varargin
end
[options, dataPairs] = timeSeriesPreparation.internal.optionsEntry( ...
    "detectImpulses", ["Epoch" "Priors"], varargin);
data = dataArguments(dataPairs{:});
madToSigma = 1.4826;                                % MAD -> sigma for Gaussian noise (Hampel 1974)
[K, M] = size(r);
if ~ismatrix(r) || ~(M == 1 || M == 3)
    error("timeSeriesPreparation:detectImpulses:inputShape", ...
        "r must be Kx1 or Kx3 -> got %s (samples down the columns)", mat2str(size(r)));
end
t = data.Epoch;
timeSeriesPreparation.internal.validateEpoch(t, K, ...
    "timeSeriesPreparation:detectImpulses:inputEpoch", ...
    "timeSeriesPreparation:detectImpulses:inputShape");
h = options.Response(:);
if numel(h) < 2 || numel(h) > K || any(~isfinite(h)) || ~any(h - h(1))
    error("timeSeriesPreparation:detectImpulses:inputResponse", ...
        "'Response' must be a finite, non-constant template of 2..K samples " + ...
        "-> pass the CRN impulse response at the sample rate");
end
if options.Threshold <= 0 || options.PriorWindow_s <= 0
    error("timeSeriesPreparation:detectImpulses:inputRange", ...
        "Threshold and PriorWindow_s must be > 0 -> got %g, %g", ...
        options.Threshold, options.PriorWindow_s);
end
priors = timeSeriesPreparation.internal.validatePriors(data.Priors, ...
    timeSeriesPreparation.qc.eventTable(), "timeSeriesPreparation:detectImpulses:inputPriors");
L = numel(h);
hCentred = h - mean(h);
hUnit = hCentred / norm(hCentred);                  % zero-mean, unit-norm matched filter
templateGain = dot(hUnit, h);                       % a pulse a*h gives c = a * templateGain
axisNames = "all"; if M == 3, axisNames = ["x","y","z"]; end
score = zeros(K, M); amp = zeros(K, M); noiseSigma = nan(1, M); nanCount = zeros(1, M);
tStartAll = datetime.empty(0, 1); tStartAll.TimeZone = 'UTC'; tEndAll = tStartAll;
axisAll = string.empty(0, 1); amplitudeAll = zeros(0, 1); sigmaAll = zeros(0, 1);
scoreAll = zeros(0, 1);
for m = 1:M
    x = r(:, m); bad = ~isfinite(x);                % Inf counts as NaN (R-005)
    nanCount(m) = nnz(bad); x(bad) = 0;
    c = zeros(K, 1);
    % c(t) = sum_i x(t+i-1) hUnit(i), zero beyond the end
    for i = 1:L
        c(1:K - i + 1) = c(1:K - i + 1) + hUnit(i) * x(i:K);
    end
    % a window running past the end sees the zero padding as a step: not evaluable
    c(K - L + 2:K) = 0;
    % the L-1 forced zeros are no correlations (N-018)
    ok = ~bad; ok(K - L + 2:K) = false;
    fin = c(ok);
    s = madToSigma * median(abs(fin - median(fin)));
    if ~(s > 0)
        s = NaN;
        warning("timeSeriesPreparation:detectImpulses:zeroScale", ...
            "channel %d: the robust scale of the filter output is 0 or undefined " + ...
            "-> its scores are NaN and it yields no pulse; check for held or missing data", m);
    end
    noiseSigma(m) = s;
    score(:, m) = c / s;
    amp(:, m) = c / templateGain;
    % local maxima of |score| above the threshold, greedy suppression within L samples
    a = abs(score(:, m)); a(bad) = 0;
    % in the order found (X-16)
    q = timeSeriesPreparation.internal.suppressPeaks(a, options.Threshold, L, true(K, 1));
    tStartAll = [tStartAll; t(q)]; tEndAll = [tEndAll; t(min(K, q + L - 1))]; %#ok<AGROW>
    axisAll = [axisAll; repmat(axisNames(m), numel(q), 1)]; %#ok<AGROW>
    amplitudeAll = [amplitudeAll; amp(q, m)]; %#ok<AGROW>
    sigmaAll = [sigmaAll; repmat(s / templateGain, numel(q), 1)]; %#ok<AGROW>
    scoreAll = [scoreAll; a(q)]; %#ok<AGROW>
end
n = numel(tStartAll);
confidence = erf(scoreAll / sqrt(2));
[source, confidence, matched] = timeSeriesPreparation.internal.assignPriors( ...
    tStartAll, confidence, priors, options.PriorWindow_s);
events = timeSeriesPreparation.qc.eventTable(tStartAll, tEndAll, repmat("impulse", n, 1), ...
    axisAll, amplitudeAll, sigmaAll, source, confidence);
events = sortrows(events, 'tStart');
info.score = score;
info.amplitude = amp;
info.sigmaCorr = noiseSigma;                        % deprecated in 2.3.0, removed in 3.0.0
info.templateGain = templateGain;
info.templateLength = L;
info.nanCount = nanCount;
info.unmatchedPriors = priors(~matched, :);
info.noiseSigma = noiseSigma;
info.provenance = timeSeriesPreparation.internal.provenance("qc.detectImpulses", 'Options', ...
    struct('Threshold', options.Threshold, 'PriorWindow_s', options.PriorWindow_s, 'L', L, ...
    'priors', height(priors)));
end

function data = dataArguments(data)
% The data this function takes by name: what is no option (options standard, section 2).
arguments
    data.Epoch = []
    data.Priors = []
end
end
