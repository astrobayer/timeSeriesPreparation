classdef TestReadabilityQc < matlab.unittest.TestCase
%TESTREADABILITYQC  Regression tests for the readability review of 2.2.1 in +qc and +internal.
%
%   DESCRIPTION
%     The readability review of release 2.2.1 renamed options and fields
%     of +qc and +internal and moved repeated blocks into helpers, with
%     the numbers unchanged (TestQcEquivalence holds +qc to the frozen
%     port bit for bit). This class pins what 2.3.0 added: the deprecated
%     aliases of qc.screen give the same result as the new names and
%     refuse a conflict; the companion fields (noiseSigma,
%     impulsesSkipped, perClass, templateClasses, templateClassOfEvent)
%     equal the fields they stand beside; internal.fnv1a32 is the hash
%     stageSeed and provenance used before. It also holds the suspects of
%     the review: each test of a defect fails on the 2.2.1 code, each
%     test of a by-design behaviour pins the documented behaviour.
%
%   COVERAGE
%     contract    - screen: Thrusters = ImpulsePriors, Priors =
%                   JumpPriors, a conflict raises aliasConflict, equal
%                   values do not; impulsesSkipped; noiseSigma equals
%                   sigmaRobust (residuals), sigma (hampel, detectJumps),
%                   sigmaCorr (detectImpulses) and the per-class sigma
%                   (detectTemplates); perClass, templateClasses and
%                   templateClassOfEvent equal the deprecated fields;
%                   provJsonLd refuses a qc provenance record;
%                   requirePackage names the setup option only for
%                   gracefoReading.
%     reference   - fnv1a32 of "a", "foobar" and the JSON of
%                   struct("Window", 61) against a Python rebuild of the
%                   definition; stageSeed and provenance through it;
%                   contentHash of a struct pinned (2.3.0 stream);
%                   detectJumps segments of a line with leading NaN refer
%                   to the finite-sample abscissa (documented).
%     robustness  - suspects: contentHash field names cannot alias
%                   (defect, fixed); screen outlier confidence is 1 (by
%                   design, documented); a zero robust scale warns in
%                   detectImpulses and detectTemplates (defect: silent,
%                   fixed); detectTemplates warns off 1 Hz (defect:
%                   silent, fixed); eventTable refuses non-UTC or
%                   non-datetime times and tEnd before tStart (defect,
%                   fixed).
%     precision, metamorphic, vectorisation - exempt: the 2.3.0 changes
%                   of these folders compute no new number.
%
%   ---------------------------------------------------------------------
%   timeSeriesPreparation v2.3.2 | 2026-12-05 14:00 (CET, UTC+01:00) | Matthias Weigelt with the help of Claude Code (Anthropic)

    methods (Test, TestTags = {'contract'})

        function screenThrustersAliasEqualsImpulsePriors(tc)
            [x, t, h] = pulseDay();
            thr = timeSeriesPreparation.qc.eventTable(t(1000), t(1003), "impulse", "all", ...
                NaN, NaN, "THR1B", 1);
            [m1, e1, i1] = timeSeriesPreparation.qc.screen(x, zeros(size(x)), t, ...
                Response = h, ImpulsePriors = thr);
            [m2, e2, i2] = timeSeriesPreparation.qc.screen(x, zeros(size(x)), t, ...
                Response = h, Thrusters = thr);
            tc.verifyEqual(m2, m1);
            tc.verifyTrue(isequaln(e2, e1));
            tc.verifyTrue(any(e1.source == "THR1B"), "The impulse prior was not assigned.");
            tc.verifyEqual(i2.impulses.score, i1.impulses.score);
        end

        function screenPriorsAliasEqualsJumpPriors(tc)
            [x, t] = pulseDay();
            ecl = timeSeriesPreparation.qc.eventTable(t(2500), t(2500), "jump", "all", ...
                NaN, NaN, "eclipse", 1);
            [m1, e1] = timeSeriesPreparation.qc.screen(x, zeros(size(x)), t, JumpPriors = ecl);
            [m2, e2] = timeSeriesPreparation.qc.screen(x, zeros(size(x)), t, Priors = ecl);
            tc.verifyEqual(m2, m1);
            tc.verifyTrue(isequaln(e2, e1));
            tc.verifyTrue(any(e1.source == "eclipse"), "The jump prior was not assigned.");
        end

        function screenAliasConflict(tc)
            [x, t, h] = pulseDay();
            a = timeSeriesPreparation.qc.eventTable(t(1000), t(1003), "impulse", "all", ...
                NaN, NaN, "THR1B", 1);
            b = timeSeriesPreparation.qc.eventTable(t(1900), t(1903), "impulse", "all", ...
                NaN, NaN, "THR1B", 1);
            id = "timeSeriesPreparation:screen:aliasConflict";
            f = @(varargin) timeSeriesPreparation.qc.screen(x, zeros(size(x)), t, varargin{:});
            tc.verifyError(@() f(Response = h, ImpulsePriors = a, Thrusters = b), id);
            tc.verifyError(@() f(JumpPriors = a, Priors = b), id);
            % the same value under both names is no conflict (NaN amplitudes included)
            [~, ev] = f(Response = h, ImpulsePriors = a, Thrusters = a);
            tc.verifyGreaterThan(height(ev), 0);
        end

        function screenImpulsesSkipped(tc)
            [x, t, h] = pulseDay();
            [~, ~, i0] = timeSeriesPreparation.qc.screen(x, zeros(size(x)), t);
            [~, ~, i1] = timeSeriesPreparation.qc.screen(x, zeros(size(x)), t, Response = h);
            tc.verifyTrue(i0.impulsesSkipped);
            tc.verifyEqual(i0.impulses, "skipped: no Response given");   % type unchanged
            tc.verifyFalse(i1.impulsesSkipped);
            tc.verifyClass(i1.impulses, "struct");
        end

        function noiseSigmaCompanions(tc)
            [x, t, h] = pulseDay();
            [~, ri] = timeSeriesPreparation.qc.residuals(x, zeros(size(x)));
            tc.verifyEqual(ri.noiseSigma, ri.sigmaRobust);
            [~, hi] = timeSeriesPreparation.qc.hampel(x);
            tc.verifyEqual(hi.noiseSigma, hi.sigma);
            [~, ji] = timeSeriesPreparation.qc.detectJumps(x, Epoch = t);
            tc.verifyEqual(ji.noiseSigma, ji.sigma);
            [~, ii] = timeSeriesPreparation.qc.detectImpulses(x, Epoch = t, Response = h);
            tc.verifyEqual(ii.noiseSigma, ii.sigmaCorr);
        end

        function detectTemplatesCompanions(tc)
            [r, t] = plantedTemplate(1500);
            [events, info] = timeSeriesPreparation.qc.detectTemplates(r, Epoch = t, ...
                Satellite = "D");
            tc.verifyEqual(info.templateClasses, info.classes);
            tc.verifyEqual(info.templateClassOfEvent, info.eventClass);
            tc.verifySize(info.templateClassOfEvent, [height(events) 1]);
            tc.verifyEqual(info.perClass.thruster, info.thruster);
            tc.verifyEqual(info.perClass.thruster.noiseSigma, info.perClass.thruster.sigma);
        end

        function provJsonLdRefusesQcRecord(tc)
            p = timeSeriesPreparation.internal.provenance("qc.hampel");
            tc.verifyError(@() timeSeriesPreparation.internal.provJsonLd(p, Output = "a.nc", ...
                Creator = "A. Author"), "timeSeriesPreparation:provJsonLd:inputProvenance");
        end

        function requirePackageHintOnlyForGracefoReading(tc)
            msg = refusal(@() ...
                timeSeriesPreparation.internal.requirePackage("noSuchNamespaceTsp", "x"));
            tc.verifyFalse(contains(msg, "GracefoReading"), ...
                "The gracefoReading setup hint was given for another package.");
            tc.verifyTrue(contains(msg, "noSuchNamespaceTsp"));
        end
    end

    methods (Test, TestTags = {'reference'})

        function fnv1a32Pinned(tc)
            % Oracle: the FNV-1a definition in Python (offset 2166136261,
            % prime 16777619): "a" 0xe40c292c, "foobar" 0xbf9cf968,
            % '{"Window":61}' 0xc33d2064.
            f = @timeSeriesPreparation.internal.fnv1a32;
            tc.verifyEqual(f("a"), uint64(hex2dec("E40C292C")));
            tc.verifyEqual(f("foobar"), uint64(hex2dec("BF9CF968")));
            tc.verifyEqual(timeSeriesPreparation.internal.stageSeed("bootstrap", 7), ...
                mod(double(f("bootstrap")) + 7, 2^32));
            p = timeSeriesPreparation.internal.provenance("qc.hampel", ...
                Options = struct("Window", 61));
            tc.verifyEqual(p.optionHash, "c33d2064");
        end

        function contentHashStructPinned(tc)
            % Oracle: a Python rebuild of the 2.3.0 stream (field name as a
            % string scalar with its byte count).
            tc.verifyEqual(timeSeriesPreparation.internal.contentHash("qc", ...
                struct("hampelWindow", 61)), ...
                "197631df4348c4ecb33ca2b10e378a0f5c0c88aacf2b2549d9f6dff84c8fab27");
        end

        function detectJumpsSegmentsUseFiniteAbscissa(tc)
            % The help: intercept and slope of a segment refer to 1..n over
            % the finite samples, first and last to r. A line 0.5 + 0.01 k
            % (k the index into r) with 10 leading NaN has, on the finite
            % abscissa j = k - 10, the intercept 0.6.
            k = (1:210)';
            x = 0.5 + 0.01 * k; x(1:10) = NaN;
            [~, info] = timeSeriesPreparation.qc.detectJumps(x, Epoch = epochs(210), ...
                Model = "slope", Penalty = 1);
            seg = info.segments{1};
            tc.assertSize(seg, [1 4]);
            tc.verifyEqual(seg(1:2), [11 210]);
            tc.verifyEqual(seg(3:4), [0.6 0.01], 'AbsTol', 1e-10);
        end
    end

    methods (Test, TestTags = {'robustness'})

        function contentHashFieldNamesCannotAlias(tc)
            % Suspect (defect, fixed in 2.3.0): field names had no length,
            % so "x" + "uint8..." and "xu" + "int8..." gave one stream.
            h = @timeSeriesPreparation.internal.contentHash;
            tc.verifyNotEqual(h(struct("x", uint8(5))), h(struct("xu", int8(5))));
        end

        function screenOutlierConfidenceIsOne(tc)
            % Suspect (by design, documented): hampel flags where
            % |amplitude| / sigma > HampelThreshold, so min(1, ...) is 1.
            x = 1e-9 * randn(RandStream("twister", "Seed", 4), 3000, 1);
            x([700 1500 2200]) = [3e-8; -2e-8; 1e-8];
            [~, events] = timeSeriesPreparation.qc.screen(x, zeros(3000, 1), epochs(3000));
            out = events(events.class == "outlier", :);
            tc.assertGreaterThan(height(out), 0);
            tc.verifyEqual(out.confidence, ones(height(out), 1));
        end

        function detectImpulsesZeroScaleWarns(tc)
            % Suspect (defect, fixed in 2.3.0): a zero robust scale gave NaN
            % scores and no event without a word.
            h = sin(pi * (0:29)' / 30).^2;
            ev = tc.verifyWarning(@() timeSeriesPreparation.qc.detectImpulses(zeros(200, 1), ...
                Epoch = epochs(200), Response = h), ...
                "timeSeriesPreparation:detectImpulses:zeroScale");
            tc.verifyEqual(height(ev), 0);
        end

        function detectTemplatesZeroScaleWarns(tc)
            ev = tc.verifyWarning(@() timeSeriesPreparation.qc.detectTemplates(zeros(600, 3), ...
                Epoch = epochs(600), Satellite = "D"), ...
                "timeSeriesPreparation:detectTemplates:zeroScale");
            tc.verifyEqual(height(ev), 0);
        end

        function detectTemplatesWarnsOffOneHertz(tc)
            % Suspect (defect, fixed in 2.3.0): the 301-sample high-pass and
            % the bank's lags assume 1 Hz; other spacings passed silently.
            [r, t] = plantedTemplate(1500);
            t2 = t(1) + seconds(2 * (0:numel(t) - 1)');
            tc.verifyWarning(@() timeSeriesPreparation.qc.detectTemplates(r, Epoch = t2, ...
                Satellite = "D"), "timeSeriesPreparation:detectTemplates:notOneHertz");
            tc.verifyWarningFree(@() timeSeriesPreparation.qc.detectTemplates(r, Epoch = t, ...
                Satellite = "D"));
        end

        function eventTableRefusesBadTimes(tc)
            % Suspect (defect, fixed in 2.3.0): tStart and tEnd were not
            % checked; a wrong type failed later in the detectors.
            id = "timeSeriesPreparation:eventTable:inputTime";
            row = @(a, b) timeSeriesPreparation.qc.eventTable(a, b, "jump", "x", 1, 0.1, ...
                "unassigned", 0.5);
            t = datetime(2020, 1, 1, "TimeZone", "UTC");
            tc.verifyError(@() row(datetime(2020, 1, 1), datetime(2020, 1, 1)), id);
            tc.verifyError(@() row(0, 0), id);
            tc.verifyError(@() row(t + seconds(1), t), id);
            tc.verifyEqual(height(row(t, t + seconds(1))), 1);
        end
    end
end

% ------------------------------------------------------------------------

function [x, t, h] = pulseDay()
% 3000 white samples of 1e-9 at 1 Hz with two raised-cosine pulses (at
% 1000 and 1900), a step at 2500 and a spike at 700; UTC epochs; the pulse
% template.
    h = sin(pi * (0:29)' / 30).^2;
    x = 1e-9 * randn(RandStream("twister", "Seed", 22), 3000, 1);
    x(1000:1029) = x(1000:1029) + 8e-9 * h;
    x(1900:1929) = x(1900:1929) - 6e-9 * h;
    x(2500:end) = x(2500:end) + 5e-9;
    x(700) = 3e-8;
    t = epochs(3000);
end

function [r, t] = plantedTemplate(center)
% White noise of 1.5e-10 m/s^2 on 3000 x 3 at 1 Hz with the thruster
% template of GRACE-FO D centred at CENTER.
    b = timeSeriesPreparation.qc.templateBank();
    r = 1.5e-10 * randn(RandStream("twister", "Seed", 3), 3000, 3);
    rows = center - 60:center + 60;
    r(rows, :) = r(rows, :) + b.thruster.D;
    t = epochs(3000);
end

function t = epochs(K)
% K epochs at 1 Hz, UTC.
    t = datetime(2020, 1, 1, "TimeZone", "UTC") + seconds((0:K - 1)');
end

function msg = refusal(fn)
% The message of the error fn raises ("" if none).
    msg = "";
    try
        fn();
    catch err
        msg = string(err.message);
    end
end
