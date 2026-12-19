function [events, info] = detectTemplates(r, varargin)
%DETECTTEMPLATES  Events of the template bank in a 3-axis residual, one mask per class.
%
%   SYNTAX
%     [events, info] = timeSeriesPreparation.qc.detectTemplates(r, Epoch = t, Satellite = "D")
%     [events, info] = timeSeriesPreparation.qc.detectTemplates(r, Epoch = t, Satellite = "C", Bank = bank, Priors = thr, Threshold = 8, PriorWindow_s = 5)
%
%   DESCRIPTION
%     The labelled template bank of QC (docs/CONCEPT.md 6.1 row 2). The
%     residual is high-passed as the bank was measured: r minus its
%     moving median over 301 samples (301 s at the bank's 1 Hz); NaN and
%     Inf samples count as 0 and a window touching one is not evaluated.
%     For each template class of the bank and the given satellite, a
%     3-axis matched filter with the unit-norm template h gives the
%     filter output filterOut(t) = sum over axes and lags of h(l) r(t +
%     l); its robust sigma s is 1.4826 times the MAD of filterOut over the
%     evaluable samples. Peaks of |filterOut/s| at or above Threshold, at
%     least one template length apart (largest first), each claim their
%     neighbourhood; the positive ones are events (a negative peak, the
%     inverted shape, is none, but blocks its sidelobes, which reach 15 to
%     26 sigma for a median event) of event class "impulse", axis "all":
%     amplitude (filterOut/g) hp, the event's size at the template's
%     largest sample hp (signed, m/s^2; g = the filter output of the
%     template itself, so filterOut/g = 1 is the bank's median event),
%     sigma (s/g) |hp|. An event whose peak (lag 0, the THR1B record the
%     bank is stacked on) lies within PriorWindow_s of a prior's tStart
%     takes its source and confidence 1; the others are "unassigned" with
%     confidence erf(score/sqrt(2)). Each template class has a mask over
%     its template's support (the lags where the template reaches 5 % of
%     its peak) around every event; run adds it as layer "tpl" + the
%     class name capitalised.
%     "Template class" (the bank's "thruster") is not the event class of
%     qc.eventTable ("impulse"): every event here is an "impulse".
%     The bank's lags are samples of 1 s, so the epochs must be 1 Hz; a
%     median spacing other than 1 s gives a warning (notOneHertz), since
%     the high-pass and the template would then have the wrong duration.
%     A template class whose s is 0 or undefined (more than half of the
%     filter output equal, or nothing evaluable) has NaN scores and no
%     event; the function warns (zeroScale).
%
%   INPUTS
%     r  (K,3) double   -   Residuals on x, y, z at 1 Hz, m/s^2.
%
%   OPTIONS
%     Epoch          (K,1) datetime   [required]  Sample epochs, UTC
%                                                 datetime, 1 Hz; no
%                                                 default. From an Arc:
%                                                 Epoch =
%                                                 timeSeriesPreparation.gpsnsToUtc(arc.t).
%     Satellite      (1,1) string     [required]  Satellite of the bank
%                                                 ("C", "D"); no default.
%     Bank           (1,1) struct     []          A template bank; [] =
%                                                 qc.templateBank().
%     Threshold      (1,1) double     [8]         Score threshold, robust
%                                                 sigma.
%     Priors         (N,8) table      []          qc.eventTable rows
%                                                 (THR1B firings) to
%                                                 assign; [] = none.
%     PriorWindow_s  (1,1) double     [5]         Assignment window, s.
%
%   OUTPUTS
%     events  (N,8) table    -   qc.eventTable rows of class "impulse",
%                                sorted by tStart; tStart and tEnd span
%                                the template support around the peak.
%     info    (1,1) struct   -   Fields:
%                                templateClasses (1,C) string, the
%                                  template classes of the bank;
%                                layers (1,C) string, the layer names;
%                                templateClassOfEvent (N,1) string, the
%                                  template class of each event (rows of
%                                  events);
%                                satellite;
%                                perClass, a struct with one field per
%                                  template class, each a struct with
%                                  score (K,1), mask (K,1) logical,
%                                  noiseSigma (the filter's robust sigma
%                                  s), sigma (same value, deprecated in
%                                  2.3.0, removed in 3.0.0), gain, peak
%                                  (hp, m/s^2), support (1,2) s and
%                                  nDetected;
%                                provenance.
%                                Deprecated in 2.3.0, removed in 3.0.0:
%                                classes (= templateClasses), eventClass
%                                (= templateClassOfEvent), and the
%                                per-class structs as top-level fields
%                                info.(class) (= info.perClass.(class)),
%                                which a class named like a fixed field
%                                would overwrite.
%
%   ACCURACY
%     For white noise the score is standard normal away from gaps, so a
%     threshold of 8 gives about 1e-15 false peaks per sample. A planted
%     median-size thruster event in noise of 1.5e-10 m/s^2 scores about
%     310, its matched-filter SNR |h|/sigma = 314 (312.7 measured).
%
%   ERRORS
%     Input:
%       timeSeriesPreparation:detectTemplates:inputShape - r is not K x 3,
%           or Epoch is not K x 1.
%       timeSeriesPreparation:detectTemplates:inputEpoch - Epoch is missing,
%           not a datetime or not UTC.
%       timeSeriesPreparation:detectTemplates:unknownSatellite - Satellite
%           is missing, or the bank has no template for it.
%       timeSeriesPreparation:detectTemplates:inputRange - Threshold or
%           PriorWindow_s is not positive.
%       timeSeriesPreparation:detectTemplates:inputPriors - Priors is not a
%           qc.eventTable.
%
%   WARNINGS
%     Data:
%       timeSeriesPreparation:detectTemplates:notOneHertz - the median
%           spacing of Epoch is not 1 s, the bank's sampling.
%       timeSeriesPreparation:detectTemplates:zeroScale - the robust scale
%           of a template class's filter output is 0 or undefined; its
%           scores are NaN and it yields no event.
%
%   EXAMPLE
%     % A median thruster event planted in white noise is found at its epoch.
%     b = timeSeriesPreparation.qc.templateBank();
%     r = 1.5e-10 * randn(RandStream("twister", "Seed", 3), 3000, 3);
%     r(1440:1560, :) = r(1440:1560, :) + b.thruster.D;
%     t = datetime(2020, 1, 4, "TimeZone", "UTC") + seconds((0:2999)');
%     events = timeSeriesPreparation.qc.detectTemplates(r, Epoch = t, Satellite = "D");
%
%   LIMITATIONS
%     1 Hz epochs are required (the bank's lags are samples of 1 s);
%     other spacings are warned about, not resampled. One template class
%     so far, thruster; the x column is 0 on C (qc.templateBank).
%
%   REFERENCES
%     Turin, G. L. (1960). An introduction to matched filters. IRE Trans.
%     Inf. Theory 6, 311-329. docs/CONCEPT.md 6.1 row 2.
%
%   See also timeSeriesPreparation.qc.templateBank, timeSeriesPreparation.qc.detectImpulses, timeSeriesPreparation.qc.eventTable, timeSeriesPreparation.run, timeSeriesPreparation.gpsnsToUtc.
%
%   ---------------------------------------------------------------------
%   timeSeriesPreparation v4.0.2 | 2026-12-05 14:00 (CET, UTC+01:00) | Matthias Weigelt with the help of Claude Code (Anthropic)

arguments
    r double
end
arguments (Repeating)
    varargin
end
[options, dataPairs] = timeSeriesPreparation.internal.optionsEntry( ...
    "detectTemplates", ["Epoch" "Bank" "Priors"], varargin);
data = dataArguments(dataPairs{:});
madToSigma = 1.4826;              % MAD -> sigma for Gaussian noise (Hampel 1974)
highpassWindow = 301;             % samples = 301 s at 1 Hz, as the bank was measured (templateBank)
supportFraction = 0.05;           % a lag is in the support where |h| reaches 5 % of its peak
[K, M] = size(r);
if ~ismatrix(r) || M ~= 3
    error("timeSeriesPreparation:detectTemplates:inputShape", ...
        "r must be K x 3 (x, y, z) -> got %s", mat2str(size(r)));
end
t = data.Epoch;
timeSeriesPreparation.internal.validateEpoch(t, K, ...
    "timeSeriesPreparation:detectTemplates:inputEpoch", ...
    "timeSeriesPreparation:detectTemplates:inputShape");
bank = data.Bank;
if isempty(bank), bank = timeSeriesPreparation.qc.templateBank(); end
templateClasses = string(fieldnames(bank))';
sat = options.Satellite;
for className = templateClasses
    if sat == "" || ~isfield(bank.(className), sat)
        error("timeSeriesPreparation:detectTemplates:unknownSatellite", ...
            "the bank has no %s template for satellite '%s' " + ...
            "-> pass Satellite as in the bank (C, D)", className, sat);
    end
end
if ~(options.Threshold > 0) || ~(options.PriorWindow_s > 0)
    error("timeSeriesPreparation:detectTemplates:inputRange", ...
        "Threshold and PriorWindow_s must be > 0 -> got %g, %g", ...
        options.Threshold, options.PriorWindow_s);
end
priors = timeSeriesPreparation.internal.validatePriors(data.Priors, ...
    timeSeriesPreparation.qc.eventTable(), "timeSeriesPreparation:detectTemplates:inputPriors");
spacing = median(seconds(diff(t)));
if K >= 2 && ~(abs(spacing - 1) <= 1e-3)
    warning("timeSeriesPreparation:detectTemplates:notOneHertz", ...
        "the median Epoch spacing is %g s, but the bank's lags are samples of 1 s " + ...
        "-> resample r to 1 Hz first; the scores are not meaningful otherwise", spacing);
end

r(~isfinite(r)) = NaN;                              % Inf is treated as NaN (R-005)
y = r - movmedian(r, highpassWindow, 1, "omitnan");
bad = any(isnan(y), 2);
y(isnan(y)) = 0;
tStartAll = datetime.empty(0, 1); tStartAll.TimeZone = 'UTC';
tEndAll = tStartAll; tPeakAll = tStartAll;
amplitudeAll = zeros(0, 1); sigmaAll = zeros(0, 1); scoreAll = zeros(0, 1);
classAll = strings(0, 1);
layers = strings(1, 0);
perClass = struct();
for className = templateClasses
    h = bank.(className).(sat);
    L = size(h, 1); half = (L - 1) / 2;
    hUnit = h / norm(h, "fro");
    gain = sum(hUnit .* h, "all");
    [~, iPk] = max(abs(h(:)));
    hp = h(iPk);
    filterOut = zeros(K, 1);
    for a = 1:3
        filterOut = filterOut + conv(y(:, a), flipud(hUnit(:, a)), "same");
    end
    blind = movmax(double(bad), [half half]) > 0;
    blind([1:min(K, half), max(1, K - half + 1):K]) = true;
    filterOut(blind) = 0;
    s = madToSigma * median(abs(filterOut(~blind) - median(filterOut(~blind))));
    if ~(s > 0)
        s = NaN;
        warning("timeSeriesPreparation:detectTemplates:zeroScale", ...
            "template class %s: the robust scale of the filter output is 0 or undefined " + ...
            "-> its scores are NaN and it yields no event; check for held or missing data", ...
            className);
    end
    score = filterOut / s;
    lag = find(max(abs(h), [], 2) >= supportFraction * max(abs(h), [], "all"));
    support = [lag(1) lag(end)] - half - 1;
    % an inverted shape (negative score) is no event but blocks its sidelobes
    q = sort(timeSeriesPreparation.internal.suppressPeaks(abs(score), options.Threshold, ...
        L, score > 0));
    mask = false(K, 1);
    for k = 1:numel(q)
        mask(max(1, q(k) + support(1)):min(K, q(k) + support(2))) = true;
    end
    tStartAll = [tStartAll; t(max(1, q + support(1)))]; %#ok<AGROW>
    tEndAll = [tEndAll; t(min(K, q + support(2)))]; %#ok<AGROW>
    tPeakAll = [tPeakAll; t(q)]; %#ok<AGROW>
    amplitudeAll = [amplitudeAll; filterOut(q) / gain * hp]; %#ok<AGROW>
    sigmaAll = [sigmaAll; repmat(s / gain * abs(hp), numel(q), 1)]; %#ok<AGROW>
    scoreAll = [scoreAll; score(q)]; %#ok<AGROW>
    classAll = [classAll; repmat(className, numel(q), 1)]; %#ok<AGROW>
    name = "tpl" + upper(extractBefore(className, 2)) + extractAfter(className, 1);
    layers(end+1) = name; %#ok<AGROW>
    classInfo = struct("score", score, "mask", mask, "sigma", s, "gain", gain, "peak", hp, ...
        "support", support, "nDetected", numel(q), "noiseSigma", s);
    perClass.(className) = classInfo;
    info.(className) = classInfo;                   % deprecated in 2.3.0, removed in 3.0.0
end
n = numel(tStartAll);
confidence = erf(scoreAll / sqrt(2));
[source, confidence] = timeSeriesPreparation.internal.assignPriors( ...
    tPeakAll, confidence, priors, options.PriorWindow_s);
events = timeSeriesPreparation.qc.eventTable(tStartAll, tEndAll, repmat("impulse", n, 1), ...
    repmat("all", n, 1), amplitudeAll, sigmaAll, source, confidence);
[events, o] = sortrows(events, 'tStart');
info.classes = templateClasses;                     % deprecated in 2.3.0, removed in 3.0.0
info.layers = layers;
info.eventClass = classAll(o);                      % deprecated in 2.3.0, removed in 3.0.0
info.satellite = sat;
info.perClass = perClass;
info.templateClasses = templateClasses;
info.templateClassOfEvent = classAll(o);
info.provenance = timeSeriesPreparation.internal.provenance("qc.detectTemplates", 'Options', ...
    struct('Satellite', sat, 'Threshold', options.Threshold, ...
    'PriorWindow_s', options.PriorWindow_s, 'priors', height(priors), 'classes', templateClasses));
end

function data = dataArguments(data)
% The data this function takes by name: what is no option (options standard, section 2).
arguments
    data.Epoch = []
    data.Bank = []
    data.Priors = []
end
end
