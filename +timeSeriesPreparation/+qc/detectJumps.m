function [events, info] = detectJumps(r, varargin)
%DETECTJUMPS  Change points in level or slope of whitened residuals by PELT with a BIC penalty; priors are assigned.
%
%   SYNTAX
%     [events, info] = timeSeriesPreparation.qc.detectJumps(r, Epoch = t)
%     [events, info] = timeSeriesPreparation.qc.detectJumps(r, Epoch = t, Model = "slope", Priors = ecl, Penalty = beta, MinSegment = 30, MaxSegment = 86400, PriorWindow_s = 60)
%
%   DESCRIPTION
%     Minimises, per channel, the sum over segments of the least-squares
%     cost plus a penalty beta per change point, by Pruned Exact Linear
%     Time (Killick, Fearnhead and Eckley 2012), which equals the
%     exhaustive optimum. Under MinSegment the pruning of a candidate is
%     deferred by MinSegment samples, since only then is the point that
%     dominates it itself admissible. The segment cost is the residual sum
%     of squares about a constant ("level") or a straight line ("slope").
%     The default penalty is the BIC value (p + 1) sigma^2 log K, p = 1
%     (level) or 2 (slope) parameters per segment plus one for the change
%     point's location, sigma the robust scale of the first differences
%     (1.4826 MAD / sqrt(2)); Penalty replaces it (squared residual
%     units). Where the MAD of the first differences is 0 (held or
%     quantised data), sigma falls back to std(diff(r))/sqrt(2), so the
%     BIC penalty does not vanish.
%     Each change point is a "jump" row: tStart = tEnd = first sample of
%     the new segment, amplitude = new minus old level at the boundary
%     (fitted lines for "slope"), sigma = sigma sqrt(1/n1 + 1/n2) for
%     "level" and the standard error of the difference of the two fitted
%     lines at the boundary for "slope", about sigma sqrt(4/n1 + 4/n2). A
%     jump within PriorWindow_s of a prior row (eclipse, MAS1B tank event)
%     takes its source and confidence 1; the others are "unassigned" with
%     confidence erf(|amplitude|/sigma/sqrt(2)). Jumps are never cut from
%     the data. NaN and Inf samples are removed before the segmentation
%     and the indices mapped back.
%     Ported from NonGravForces.qc 0.12.0 with the numbers unchanged
%     (tests/TestQcEquivalence).
%
%   INPUTS
%     r  (K,M) double   -   Whitened residuals, M = 1 (axis "all") or 3
%                           (x, y, z).
%
%   OPTIONS
%     Epoch          (K,1) datetime   [required]  Sample epochs, UTC
%                                                 datetime; no default.
%                                                 From an Arc: Epoch =
%                                                 timeSeriesPreparation.gpsnsToUtc(arc.t).
%     Model          (1,1) string     ["level"]   "level" or "slope".
%     Penalty        (1,1) double     []          Per change point,
%                                                 squared residual units;
%                                                 [] = BIC.
%     MinSegment     (1,1) double     []          Shortest segment in
%                                                 samples; [] = 2 (level)
%                                                 or 3 (slope).
%     MaxSegment     (1,1) double     [Inf]       Longest segment in
%                                                 samples, >= 2
%                                                 MinSegment; Inf = exact.
%     Priors         (N,8) table      []          qc.eventTable rows to
%                                                 assign; [] = none.
%     PriorWindow_s  (1,1) double     [60]        Assignment window, s.
%
%   OUTPUTS
%     events  (N,8) table    -   qc.eventTable rows of class "jump",
%                                sorted by tStart.
%     info    (1,1) struct   -   Fields:
%                                changePoints (1,M cell): per channel the
%                                  first sample (index into r) of each
%                                  new segment;
%                                penalty, noiseSigma, cost (1,M):
%                                  noiseSigma is the robust noise scale
%                                  sigma above;
%                                sigma (1,M): deprecated in 2.3.0,
%                                  removed in 3.0.0, old name of
%                                  noiseSigma (same values);
%                                segments (1,M cell): per channel one row
%                                  per segment, [first last level] or
%                                  [first last intercept slope]. first
%                                  and last are indices into r; the
%                                  intercept and slope refer to the
%                                  abscissa 1..n of the n finite samples
%                                  of that channel (r without its NaN and
%                                  Inf), so with gaps intercept + slope *
%                                  first is not the level at first;
%                                model; provenance.
%
%   ACCURACY
%     Exact optimisation for the stated cost and penalty (with the
%     default MaxSegment Inf); the ported tests hold it to the exhaustive
%     optimum of an independent Python oracle, bitwise in the indices. A
%     step h in white noise sigma is found when h^2 n1 n2/(n1 + n2) >
%     beta. Coloured noise without whitening gives spurious level changes:
%     whiten first.
%
%   ERRORS
%     Input:
%       timeSeriesPreparation:detectJumps:inputShape - r is not Kx1 or
%           Kx3, or Epoch is not Kx1.
%       timeSeriesPreparation:detectJumps:inputEpoch - Epoch is missing,
%           not a datetime, or not UTC.
%       timeSeriesPreparation:detectJumps:inputRange - Penalty is not
%           positive, MinSegment is below 2 (3 for slope) or not an
%           integer, MaxSegment is below 2 MinSegment or not an integer
%           or Inf, or PriorWindow_s is not positive.
%       timeSeriesPreparation:detectJumps:inputPriors - Priors is not a
%           qc.eventTable.
%     Data:
%       timeSeriesPreparation:detectJumps:dataEmpty - a channel has fewer
%           than 2 MinSegment finite samples.
%
%   EXAMPLE
%     % A 4-sigma step in 1000 white samples.
%     x = randn(RandStream("twister", "Seed", 5), 1000, 1); x(601:end) = x(601:end) + 4;
%     t = datetime(2020, 1, 1, "TimeZone", "UTC") + seconds((0:999)');
%     [events, info] = timeSeriesPreparation.qc.detectJumps(x, Epoch = t);
%
%   LIMITATIONS
%     Quadratic when pruning keeps many candidates, which happens on a
%     long series with few jumps (about 3 min for one day of three axes
%     at 1 Hz with the port, 36 s in 2.1.0). Each step is vectorised over
%     the candidates, whose cumulative sums and F(tau) are cached beside
%     them. A finite MaxSegment bounds the candidates and makes it
%     linear, at the price of a change point at least every MaxSegment
%     samples: the optimum is then the constrained one (the default stays
%     exact).
%
%   REFERENCES
%     Killick, R., Fearnhead, P., Eckley, I. A. (2012). Optimal detection
%     of changepoints with a linear computational cost. J. Am. Stat.
%     Assoc. 107, 1590-1598. Schwarz, G. (1978). Estimating the dimension
%     of a model. Ann. Stat. 6, 461-464.
%
%   See also timeSeriesPreparation.qc.residuals, timeSeriesPreparation.qc.eventTable, timeSeriesPreparation.qc.screen, timeSeriesPreparation.gpsnsToUtc.
%
%   ---------------------------------------------------------------------
%   timeSeriesPreparation v4.0.0 | 2026-12-05 14:00 (CET, UTC+01:00) | Matthias Weigelt with the help of Claude Code (Anthropic)

arguments
    r double
end
arguments (Repeating)
    varargin
end
[options, dataPairs] = timeSeriesPreparation.internal.optionsEntry( ...
    "detectJumps", ["Epoch" "Priors"], varargin);
data = dataArguments(dataPairs{:});
madToSigma = 1.4826;                                % MAD -> sigma for Gaussian noise (Hampel 1974)
[K, M] = size(r);
if ~ismatrix(r) || ~(M == 1 || M == 3)
    error("timeSeriesPreparation:detectJumps:inputShape", ...
        "r must be Kx1 or Kx3 -> got %s (samples down the columns)", mat2str(size(r)));
end
t = data.Epoch;
timeSeriesPreparation.internal.validateEpoch(t, K, ...
    "timeSeriesPreparation:detectJumps:inputEpoch", ...
    "timeSeriesPreparation:detectJumps:inputShape");
isSlopeModel = options.Model == "slope";            % logical, used as 0/1 below
p = 1 + isSlopeModel;                               % parameters per segment
minSeg = options.MinSegment;
if isempty(minSeg), minSeg = 2 + isSlopeModel; end
if ~isscalar(minSeg) || minSeg < 2 + isSlopeModel || minSeg ~= fix(minSeg)
    error("timeSeriesPreparation:detectJumps:inputRange", ...
        "MinSegment must be an integer >= %d for %s -> got %s", ...
        2 + isSlopeModel, options.Model, mat2str(minSeg));
end
maxSeg = options.MaxSegment;
if ~(maxSeg >= 2 * minSeg) || (isfinite(maxSeg) && maxSeg ~= fix(maxSeg))
    error("timeSeriesPreparation:detectJumps:inputRange", ...
        "MaxSegment must be an integer >= 2 MinSegment = %d, or Inf -> got %g", 2 * minSeg, maxSeg);
end
if ~isempty(options.Penalty) && ~(isscalar(options.Penalty) && options.Penalty > 0)
    error("timeSeriesPreparation:detectJumps:inputRange", ...
        "Penalty must be a positive scalar -> got %s", mat2str(options.Penalty));
end
if options.PriorWindow_s <= 0
    error("timeSeriesPreparation:detectJumps:inputRange", ...
        "PriorWindow_s must be > 0 -> got %g", options.PriorWindow_s);
end
priors = timeSeriesPreparation.internal.validatePriors(data.Priors, ...
    timeSeriesPreparation.qc.eventTable(), "timeSeriesPreparation:detectJumps:inputPriors");
axisNames = "all"; if M == 3, axisNames = ["x","y","z"]; end
changePoints = cell(1, M); segments = cell(1, M);
penalty = nan(1, M); noiseSigma = nan(1, M); cost = nan(1, M);
tStartAll = datetime.empty(0, 1); tStartAll.TimeZone = 'UTC';
axisAll = string.empty(0, 1); amplitudeAll = zeros(0, 1); sigmaAll = zeros(0, 1);
for m = 1:M
    idx = find(isfinite(r(:, m)));                  % Inf is removed like NaN (R-004)
    x = r(idx, m); n = numel(x);
    if n < 2 * minSeg
        error("timeSeriesPreparation:detectJumps:dataEmpty", ...
            "channel %d has %d finite samples, fewer than 2 MinSegment = %d " + ...
            "-> pass a longer series", m, n, 2 * minSeg);
    end
    d = diff(x); s = madToSigma * median(abs(d - median(d))) / sqrt(2);
    % more than half the differences equal (held or quantised data): non-robust
    % fallback, 0 only for a constant channel (N-017)
    if s == 0
        s = std(d) / sqrt(2);
    end
    noiseSigma(m) = s;
    if isempty(options.Penalty)
        % BIC: p segment parameters plus the change-point location
        beta = (p + 1) * max(s, realmin)^2 * log(n);
    else
        beta = options.Penalty;
    end
    penalty(m) = beta;
    [cp, Fopt, seg] = localPelt(x, beta, minSeg, isSlopeModel, maxSeg);
    cost(m) = Fopt;
    changePoints{m} = idx(cp)';                     % first sample (index into r) of each segment
    segments{m} = [idx(seg(:, 1)) idx(seg(:, 2)) seg(:, 3:end)];
    for q = 1:numel(cp)
        % old and new segment [first last intercept (slope)], local indices
        a = seg(q, :); b = seg(q + 1, :);
        n1 = a(2) - a(1) + 1; n2 = b(2) - b(1) + 1;
        if isSlopeModel
            tb = b(1);                              % boundary sample (local index)
            levelOld = a(3) + a(4) * tb; levelNew = b(3) + b(4) * tb;
            % variance of each fitted line at tb, s^2 (1/n + (tb - tmean)^2 / Stt),
            % Stt = n (n^2 - 1) / 12 (about 4 s^2 / n each) (N-009)
            v1 = 1 / n1 + (tb - (a(1) + a(2)) / 2)^2 / (n1 * (n1^2 - 1) / 12);
            v2 = 1 / n2 + (tb - (b(1) + b(2)) / 2)^2 / (n2 * (n2^2 - 1) / 12);
        else
            levelOld = a(3); levelNew = b(3);
            v1 = 1 / n1; v2 = 1 / n2;
        end
        tStartAll(end + 1, 1) = t(idx(cp(q))); axisAll(end + 1, 1) = axisNames(m); %#ok<AGROW>
        amplitudeAll(end + 1, 1) = levelNew - levelOld; %#ok<AGROW>
        sigmaAll(end + 1, 1) = s * sqrt(v1 + v2); %#ok<AGROW>
    end
end
n = numel(tStartAll);
confidence = erf(abs(amplitudeAll) ./ max(sigmaAll, realmin) / sqrt(2));
[source, confidence] = timeSeriesPreparation.internal.assignPriors( ...
    tStartAll, confidence, priors, options.PriorWindow_s);
events = timeSeriesPreparation.qc.eventTable(tStartAll, tStartAll, repmat("jump", n, 1), ...
    axisAll, amplitudeAll, sigmaAll, source, confidence);
events = sortrows(events, 'tStart');
info.changePoints = changePoints;
info.penalty = penalty;
info.sigma = noiseSigma;                            % deprecated in 2.3.0, removed in 3.0.0
info.cost = cost;
info.segments = segments;
info.model = options.Model;
info.noiseSigma = noiseSigma;
provOpt = struct('Model', options.Model, 'Penalty', options.Penalty, 'MinSegment', minSeg, ...
    'PriorWindow_s', options.PriorWindow_s, 'priors', height(priors));
% the default (exact) leaves the record as in 2.1.0
if isfinite(maxSeg), provOpt.MaxSegment = maxSeg; end
info.provenance = timeSeriesPreparation.internal.provenance("qc.detectJumps", 'Options', provOpt);
end

function [cp, Fopt, seg] = localPelt(x, beta, minSeg, isSlopeModel, maxSeg)
%LOCALPELT Exact penalised segmentation (Killick 2012): F(t) = min_tau F(tau) + C(tau+1..t) + beta.
n = numel(x);
tt = (1:n)';
S1 = [0; cumsum(x)]; S2 = [0; cumsum(x.^2)];
if isSlopeModel
    St = [0; cumsum(tt)]; Stt = [0; cumsum(tt.^2)]; Sxt = [0; cumsum(x .* tt)];
end
F = [-beta; inf(n, 1)];                              % F(tau) stored at index tau+1
prev = zeros(n + 1, 1);
% Candidate last change points tau (0-based), ascending. The admissible ones
% (the new segment tau+1..t has at least minSeg samples) sit in R with their
% cumulative sums and F(tau) cached beside them, so no step gathers (X-16);
% the too-recent ones wait in the queue Q(qh:qt), each moving to R once.
% Pruning is deferred (N-004): F(tau) + C(tau+1..t) > F(t) rules tau out only
% for ends s at which t is itself admissible, s >= t + minSeg; until then tau
% stays a candidate, and DA holds the step at which it leaves R.
R = zeros(0, 1); A1 = R; A2 = R; FA = R; DA = R;
if isSlopeModel, At = R; Att = R; Axt = R; end
Q = zeros(n + 1, 1); qh = 1; qt = 1;                 % tau = 0 waits first
for t = minSeg:n
    while qh <= qt && t - Q(qh) >= minSeg
        tau = Q(qh); qh = qh + 1;
        R(end + 1, 1) = tau; A1(end + 1, 1) = S1(tau + 1); A2(end + 1, 1) = S2(tau + 1); %#ok<AGROW>
        FA(end + 1, 1) = F(tau + 1); DA(end + 1, 1) = Inf; %#ok<AGROW>
        if isSlopeModel
            At(end + 1, 1) = St(tau + 1); Att(end + 1, 1) = Stt(tau + 1); %#ok<AGROW>
            Axt(end + 1, 1) = Sxt(tau + 1); %#ok<AGROW>
        end
    end
    drop = DA <= t | t - R > maxSeg;                 % pruned minSeg steps ago, or too long (P-002)
    if any(drop)
        keep = ~drop;
        R = R(keep); A1 = A1(keep); A2 = A2(keep); FA = FA(keep); DA = DA(keep);
        if isSlopeModel, At = At(keep); Att = Att(keep); Axt = Axt(keep); end
    end
    if isempty(R), qt = qt + 1; Q(qt) = t; continue; end
    nn = t - R;                                      % segment lengths, column
    sx = S1(t + 1) - A1; sxx = S2(t + 1) - A2;
    if isSlopeModel
        st = St(t + 1) - At; stt = Stt(t + 1) - Att; sxt = Sxt(t + 1) - Axt;
        detM = nn .* stt - st.^2;                    % determinant of the 2x2 normal matrix
        bb = (nn .* sxt - st .* sx) ./ detM;         % slope
        aa = (sx - bb .* st) ./ nn;                  % intercept
        c = sxx - 2 * aa .* sx - 2 * bb .* sxt + nn .* aa.^2 + 2 * aa .* bb .* st + bb.^2 .* stt;
    else
        c = sxx - sx.^2 ./ nn;
    end
    c = max(c, 0);
    vals = FA + c + beta;                            % F(tau) + C(tau+1..t) + beta, per candidate
    [Fmin, k] = min(vals);
    F(t + 1) = Fmin;
    prev(t + 1) = R(k);
    pr = vals - beta > Fmin;                         % F(tau) + C > F(t): leaves R at t + minSeg
    DA(pr) = min(DA(pr), t + minSeg);
    qt = qt + 1; Q(qt) = t;
end
% backtrack
bounds = n; tau = prev(n + 1);
while tau > 0
    bounds(end + 1) = tau; %#ok<AGROW>
    tau = prev(tau + 1);
end
bounds = flip(bounds);                               % last sample of each segment
first = [1, bounds(1:end - 1) + 1];
cp = first(2:end);
Fopt = F(n + 1);
nseg = numel(bounds);
seg = zeros(nseg, 3 + isSlopeModel);
for q = 1:nseg
    a = first(q); b = bounds(q); xs = x(a:b);
    if isSlopeModel
        A = [ones(b - a + 1, 1) (a:b)']; coef = A \ xs; seg(q, :) = [a b coef'];
    else
        seg(q, :) = [a b mean(xs)];
    end
end
end

function data = dataArguments(data)
% The data this function takes by name: what is no option (options standard, section 2).
arguments
    data.Epoch = []
    data.Priors = []
end
end
