function [mask, events, info] = screen(measured, modelled, epoch, options)
%SCREEN  Quality-control orchestrator: residuals, outliers, impulses, jumps, then the mask and the event table.
%
%   SYNTAX
%     [mask, events, info] = timeSeriesPreparation.qc.screen(measured, modelled, epoch)
%     [mask, events, info] = timeSeriesPreparation.qc.screen(measured, modelled, epoch, Response = crn, ImpulsePriors = thr, JumpPriors = ecl)
%
%   DESCRIPTION
%     1. r = qc.residuals(measured, modelled, Bias, Scale, Whitening,
%        Window).
%     2. Outliers: qc.hampel(r, HampelWindow, HampelThreshold,
%        HampelMinSigma).
%     3. Impulses, skipped (and said so in info) without a Response, since
%        no pulse shape is assumed: qc.detectImpulses on the residual with
%        only the isolated outliers (runs of at most 2 samples) replaced by
%        the local median, with ImpulsePriors and ImpulseThreshold. Hampel
%        also flags the peaks of a strong pulse, in runs of several
%        samples; replacing those would destroy the pulse, while a one- or
%        two-sample spike must not reach the matched filter. Detected
%        pulses claim their samples (their outlier flags are withdrawn)
%        and are blanked before the jump search.
%     4. Jumps: qc.detectJumps with JumpModel, JumpPenalty, JumpMinSegment
%        and JumpPriors, on the residual with outliers replaced and pulses
%        blanked.
%     mask marks outliers and the samples spanned by impulses; jumps are
%     reported, never masked. events is the three detectors' event table,
%     sorted by tStart. An outlier row has amplitude r - median, sigma the
%     hampel noise scale and confidence min(1, |amplitude| / sigma /
%     HampelThreshold), which is 1 for every flagged sample, since hampel
%     flags exactly where |amplitude| / sigma > HampelThreshold. The
%     detectors' PriorWindow_s keep their defaults (5 s impulses, 60 s
%     jumps); call them directly for other windows.
%     Ported from NonGravForces.qc 0.12.0 with the numbers unchanged
%     (tests/TestQcEquivalence).
%
%   INPUTS
%     measured  (K,M) double     -   Measured observable, M = 1 or 3.
%     modelled  (K,M) double     -   Modelled observable.
%     epoch     (K,1) datetime   -   Sample epochs, UTC datetime. From an
%                                    Arc: timeSeriesPreparation.gpsnsToUtc(arc.t).
%
%   OPTIONS
%     Bias              (1,M) double   [zeros]    As qc.residuals.
%     Scale             (M,M) double   [eye]      As qc.residuals.
%     Whitening         (1,1) string   ["none"]   As qc.residuals.
%     Window            (1,1) double   []         As qc.residuals.
%     HampelWindow      (1,1) double   [61]       Samples.
%     HampelThreshold   (1,1) double   [4]        Sigma.
%     HampelMinSigma    (1,1) double   [0]        Floor on hampel's robust
%                                                 sigma, units of the
%                                                 residuals (quantised
%                                                 data).
%     Response          (L,1) double   []         Pulse template; [] skips
%                                                 the impulse step.
%     ImpulsePriors     (N,8) table    []         Impulse priors
%                                                 (qc.eventTable, e.g.
%                                                 THR1B firings); [] =
%                                                 none.
%     ImpulseThreshold  (1,1) double   [5]        Sigma.
%     JumpPriors        (N,8) table    []         Jump priors
%                                                 (qc.eventTable, e.g.
%                                                 eclipse, MAS1B); [] =
%                                                 none.
%     JumpModel         (1,1) string   ["level"]  "level" or "slope".
%     JumpPenalty       (1,1) double   []         Default BIC.
%     JumpMinSegment    (1,1) double   [30]       Samples: the CRN width;
%                                                 shorter level changes are
%                                                 pulses or outliers.
%     Thrusters         (N,8) table    -  []      (deprecated in 2.3.0,
%                                                 removed in 3.0.0) - old
%                                                 name of ImpulsePriors.
%     Priors            (N,8) table    -  []      (deprecated in 2.3.0,
%                                                 removed in 3.0.0) - old
%                                                 name of JumpPriors.
%
%   OUTPUTS
%     mask    (K,M) logical   -   True = do not use the sample.
%     events  (N,8) table     -   qc.eventTable of all detections.
%     info    (1,1) struct    -   Fields: residual (whitened, untouched);
%                                 residualClean (outliers replaced, pulses
%                                 NaN); residualInfo; outliers (after the
%                                 pulses claimed theirs); isolatedOutliers;
%                                 impulsesSkipped (1,1) logical, true
%                                 without a Response; impulses, the
%                                 detectImpulses info struct, or the
%                                 string "skipped: no Response given" when
%                                 impulsesSkipped; jumps (detectJumps
%                                 info); counts (outlier, impulse, jump);
%                                 provenance.
%
%   ACCURACY
%     The composition of the four units; see theirs. A level step may
%     register once as an impulse candidate at its edge; the jump is then
%     located at the end of that window, up to L samples late. On the
%     ported tests' synthetic day (2 pulses, 1 step, 1 spike in 3000 white
%     samples) the spike and both pulses are masked and the step is
%     reported once.
%
%   ERRORS
%     Input:
%       timeSeriesPreparation:screen:inputShape - measured and modelled
%           are not Kx1 or Kx3 of one size, or epoch is not a Kx1
%           datetime.
%       timeSeriesPreparation:screen:inputEpoch - epoch is not UTC.
%       timeSeriesPreparation:screen:aliasConflict - an option and its
%           deprecated alias (ImpulsePriors and Thrusters, JumpPriors and
%           Priors) are both given and differ.
%     The identifiers of qc.residuals, qc.hampel, qc.detectImpulses and
%     qc.detectJumps propagate.
%
%   EXAMPLE
%     % A spike and a step in white noise, no pulse template.
%     x = 1e-9 * randn(RandStream("twister", "Seed", 4), 3000, 1);
%     x(700) = 3e-8; x(2500:end) = x(2500:end) + 5e-9;
%     t = datetime(2020, 1, 1, "TimeZone", "UTC") + seconds((0:2999)');
%     [mask, events] = timeSeriesPreparation.qc.screen(x, zeros(3000, 1), t);
%
%   LIMITATIONS
%     One arc at a time; the order of the steps is fixed.
%
%   REFERENCES
%     NonGravForces.qc 0.12.0 (3cc0123); docs/CONCEPT.md 6.1, row 2.
%
%   See also timeSeriesPreparation.qc.residuals, timeSeriesPreparation.qc.hampel, timeSeriesPreparation.qc.detectImpulses, timeSeriesPreparation.qc.detectJumps, timeSeriesPreparation.qc.eventTable, timeSeriesPreparation.mask, timeSeriesPreparation.gpsnsToUtc.
%
%   ---------------------------------------------------------------------
%   timeSeriesPreparation v3.0.1 | 2026-12-05 14:00 (CET, UTC+01:00) | Matthias Weigelt with the help of Claude Code (Anthropic)

arguments
    measured double
    modelled double
    epoch
    options.Bias double = []
    options.Scale double = []
    options.Whitening (1,1) string = "none"
    options.Window double = []
    options.HampelWindow (1,1) double = 61
    options.HampelThreshold (1,1) double = 4
    options.HampelMinSigma (1,1) double {mustBeNonnegative} = 0
    options.Response double = []
    options.ImpulsePriors = []
    options.ImpulseThreshold (1,1) double = 5
    options.JumpPriors = []
    options.JumpModel (1,1) string = "level"
    options.JumpPenalty double = []
    options.JumpMinSegment (1,1) double = 30
    options.Thrusters = []
    options.Priors = []
end
[K, M] = size(measured);
if ~ismatrix(measured) || ~isequal(size(measured), size(modelled)) || ~(M == 1 || M == 3)
    error("timeSeriesPreparation:screen:inputShape", ...
        "measured and modelled must be Kx1 or Kx3 of the same size -> got %s and %s", ...
        mat2str(size(measured)), mat2str(size(modelled)));
end
if ~isdatetime(epoch) || ~isequal(size(epoch), [K 1])
    error("timeSeriesPreparation:screen:inputShape", ...
        "epoch must be a Kx1 = %dx1 datetime -> got a %s %s", ...
        K, mat2str(size(epoch)), class(epoch));
end
if isempty(epoch.TimeZone) || ~strcmp(epoch.TimeZone, 'UTC')
    error("timeSeriesPreparation:screen:inputEpoch", ...
        "epoch must carry TimeZone UTC -> set epoch.TimeZone = 'UTC'");
end
impulsePriors = resolveAlias(options.ImpulsePriors, options.Thrusters, ...
    "ImpulsePriors", "Thrusters");
jumpPriors = resolveAlias(options.JumpPriors, options.Priors, "JumpPriors", "Priors");
[r, rinfo] = timeSeriesPreparation.qc.residuals(measured, modelled, 'Bias', options.Bias, ...
    'Scale', options.Scale, 'Whitening', options.Whitening, 'Window', options.Window);
[outl, hinfo] = timeSeriesPreparation.qc.hampel(r, 'Window', options.HampelWindow, ...
    'Threshold', options.HampelThreshold, 'MinSigma', options.HampelMinSigma);
% isolated outliers: flagged runs of at most 2 samples (a spike); longer runs may be the peaks of a pulse
isolated = false(K, M);
for m = 1:M
    d = diff([false; outl(:, m); false]); starts = find(d == 1); ends = find(d == -1) - 1;
    for q = reshape(find(ends - starts + 1 <= 2), 1, [])
        isolated(starts(q):ends(q), m) = true;
    end
end
% all outliers replaced: the jump search sees no spikes and no pulse peaks
rc = r; rc(outl) = hinfo.median(outl);
% only spikes replaced: the matched filter sees the pulses intact
ri = r; ri(isolated) = hinfo.median(isolated);
axisNames = "all"; if M == 3, axisNames = ["x","y","z"]; end
pulseMask = false(K, M);
info.isolatedOutliers = isolated;
info.impulsesSkipped = isempty(options.Response);
if info.impulsesSkipped
    evI = timeSeriesPreparation.qc.eventTable(); info.impulses = "skipped: no Response given";
else
    L = numel(options.Response);
    [evI, iinfo] = timeSeriesPreparation.qc.detectImpulses(ri, 'Epoch', epoch, ...
        'Response', options.Response, 'Priors', impulsePriors, ...
        'Threshold', options.ImpulseThreshold);
    info.impulses = iinfo;
    % the first sample of each pulse (lowest index, as find(.., 1))
    [~, first] = ismember(evI.tStart, epoch);
    for e = 1:height(evI)
        q = first(e);
        cols = 1:M; if M == 3, cols = find(axisNames == evI.axis(e)); end
        span = q:min(K, q + L - 1);
        pulseMask(span, cols) = true;
        outl(span, cols) = false;                     % the pulse owns its samples
        rc(span, cols) = NaN;                         % blank the pulse for the jump search
    end
end
mask = outl | pulseMask;
% outlier events: one row per flagged sample. Its confidence is 1: hampel
% flagged it because |amplitude| / sigma > HampelThreshold.
[iK, iM] = find(outl);
nOutliers = numel(iK);
tO = epoch(iK); amO = r(outl) - hinfo.median(outl); sgO = hinfo.noiseSigma(outl);
outlierConfidence = min(1, abs(amO) ./ max(sgO, realmin) / options.HampelThreshold);
evO = timeSeriesPreparation.qc.eventTable(tO, tO, repmat("outlier", nOutliers, 1), ...
    axisNames(iM)', amO, sgO, repmat("unassigned", nOutliers, 1), outlierConfidence);
jargs = {'Epoch', epoch, 'Model', options.JumpModel, 'Priors', jumpPriors, ...
    'MinSegment', options.JumpMinSegment};
if ~isempty(options.JumpPenalty), jargs = [jargs, {'Penalty', options.JumpPenalty}]; end
[evJ, jinfo] = timeSeriesPreparation.qc.detectJumps(rc, jargs{:});
info.jumps = jinfo;
events = sortrows([evO; evI; evJ], 'tStart');
info.residual = r;
info.residualClean = rc;
info.residualInfo = rinfo;
info.outliers = outl;
info.counts = struct('outlier', height(evO), 'impulse', height(evI), 'jump', height(evJ));
info.provenance = timeSeriesPreparation.internal.provenance("qc.screen", 'Options', ...
    struct('Whitening', options.Whitening, 'Window', options.Window, ...
    'HampelWindow', options.HampelWindow, 'HampelThreshold', options.HampelThreshold, ...
    'HampelMinSigma', options.HampelMinSigma, 'ImpulseThreshold', options.ImpulseThreshold, ...
    'JumpModel', options.JumpModel, 'JumpMinSegment', options.JumpMinSegment, ...
    'responseGiven', ~isempty(options.Response)));
end

function value = resolveAlias(value, oldValue, name, oldName)
% The option VALUE, or its deprecated alias OLDVALUE when only that is given;
% both given and different is an error.
if ~isempty(oldValue)
    if ~isempty(value) && ~isequaln(value, oldValue)
        error("timeSeriesPreparation:screen:aliasConflict", ...
            "%s and its deprecated alias %s are both given and differ -> pass %s only", ...
            name, oldName, name);
    end
    value = oldValue;
end
end
