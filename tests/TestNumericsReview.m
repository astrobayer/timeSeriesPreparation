classdef TestNumericsReview < matlab.unittest.TestCase
%TESTNUMERICSREVIEW  Regression tests for the findings of the numerics review of 2.1.0.
%
%   DESCRIPTION
%     The numerics review of release 2.1.0 (2026-12-04) backed each finding
%     with a probe. The probes of the defects that 2.2.0 fixes are kept
%     here as regression tests, each named after its finding and checked
%     against an oracle independent of the code: a closed form, a hand
%     computation, an exhaustive search, an invariant, a Monte Carlo of
%     the documented model or statsmodels 0.15. Findings whose natural
%     home is an existing suite are tested there (arma2acvTest,
%     synthTimeSeriesTest, spec2acvTest); this class holds the rest.
%
%   COVERAGE
%     reference   - N-003: the exact MLE of an invertible MA(2) outside
%                   the region the old MA map could reach (tsFitArima and
%                   tsFitSarima) against statsmodels; N-004: detectJumps
%                   equals the exhaustive optimum under MinSegment (two
%                   hand cases, 200 random cases); N-005, N-006: standard
%                   errors against closed-form profile likelihoods; N-007:
%                   a d = 1 fit near the unit root returns; N-008: order
%                   selection invariant to the unit; N-016: bootstrap
%                   half-width equals the Gaussian one; L-006: forecast
%                   variances in closed form; S-001, S-004, S-008; N-009:
%                   slope-jump sigma against the replicate scatter;
%                   N-010, N-013, N-015: Monte Carlo of the documented
%                   model; N-014, S-006, R-007, N-012, L-003 closed forms
%                   and definitions; L-005, R-001, R-002 (fill, crnApply,
%                   align); L-002: bootstrap block starts, substreams and
%                   normalisation; N-011: hampel false-alarm rate.
%     robustness  - N-017, R-004 (detectJumps on quantised data and Inf);
%                   R-003, L-001 (hampel: zero sigma, MinSigma, edges,
%                   Inf); N-018, R-005, N-019 (detectImpulses,
%                   detectTemplates); R-006, R-008, R-010, R-011
%                   (documented refusals and MaxLag 0).
%
%   ---------------------------------------------------------------------
%   timeSeriesPreparation v2.2.0 | 2026-12-04 12:00 (CET, UTC+01:00) | Matthias Weigelt with the help of Claude Code (Anthropic)

    methods (Test, TestTags = {'reference'})

        function n003MaRegionArima(tc)
            % theta = [1.0 0.5] is invertible (roots of 1 + z + 0.5 z^2 have
            % modulus sqrt(2)) but has theta1 + theta2 > 1, outside the
            % region the unflipped PACF map reached. Oracle: statsmodels
            % 0.15 SARIMAX(order=(0,0,2), trend='n') exact MLE on the same
            % series: llf -1430.7852174539207, theta [0.98125 0.50792].
            % The old code stopped at -1470.28.
            y = ma2Series();
            m = timeSeriesPreparation.tsmodels.tsFitArima(y, 0, 0, 2, Constant = false);
            tc.verifyGreaterThan(m.logL, -1430.7852174539207 - 1e-3);
            tc.verifyEqual(m.ma, [0.9812502520706003 0.5079208442723426], 'AbsTol', 1e-3);
        end

        function n003MaRegionSarima(tc)
            % The same series and oracle through tsFitSarima's exact path.
            y = ma2Series();
            m = timeSeriesPreparation.tsmodels.tsFitSarima(y, [0 0 2], [0 0 0], 1, ...
                Method = "exact", Constant = false);
            tc.verifyGreaterThan(m.logL, -1430.7852174539207 - 1e-3);
            tc.verifyEqual(m.ma, [0.9812502520706003 0.5079208442723426], 'AbsTol', 2e-3);
        end

        function n004PeltMinSegment2(tc)
            % Hand oracle: x = [1 -1 -2 2 -2 3 2 -3], beta = 4,
            % MinSegment = 2. No change point: RSS about the mean 0 is 36.
            % Immediate pruning dropped tau = 0 at t = 7 and returned a
            % change at 6 with objective 37.867.
            x = [1 -1 -2 2 -2 3 2 -3]';
            [~, info] = timeSeriesPreparation.qc.detectJumps(x, Epoch = epochs(numel(x)), ...
                Penalty = 4, MinSegment = 2);
            tc.verifyEqual(info.cost, 36, 'AbsTol', 1e-12);
            tc.verifyEmpty(info.changePoints{1});
        end

        function n004PeltMinSegment3(tc)
            % Hand oracle: x = [0 -1 -3 0 -1 1 -3], beta = 1, MinSegment 3:
            % one segment, mean -1, RSS 14 (old code: 14.4167).
            x = [0 -1 -3 0 -1 1 -3]';
            [~, info] = timeSeriesPreparation.qc.detectJumps(x, Epoch = epochs(numel(x)), ...
                Penalty = 1, MinSegment = 3);
            tc.verifyEqual(info.cost, 14, 'AbsTol', 1e-12);
            tc.verifyEmpty(info.changePoints{1});
        end

        function n004PeltRandomExhaustive(tc)
            % 200 random series, n 8..40, MinSegment 2..6: the objective
            % equals the exhaustive optimal partitioning (no pruning) to
            % 1e-9 relative. About 9 % of these cases failed before.
            s = RandStream('mt19937ar', 'Seed', 4);
            betas = [0.5 1 2 4 8];
            nBad = 0;
            for k = 1:200
                n = randi(s, [8 40]); m = randi(s, [2 6]);
                if n < 2 * m, continue; end
                x = randi(s, [-3 3], n, 1) + rand(s) * randn(s, n, 1);
                beta = betas(randi(s, numel(betas)));
                [~, info] = timeSeriesPreparation.qc.detectJumps(x, Epoch = epochs(n), ...
                    Penalty = beta, MinSegment = m);
                Fex = exhaustiveLevel(x, beta, m);
                if abs(info.cost - Fex) > 1e-9 * max(1, abs(Fex)), nBad = nBad + 1; end
            end
            tc.verifyEqual(nBad, 0);
        end

        function n005SeMuScale(tc)
            % White noise with a mean: the profile nll is n/2 log(s2 +
            % (mu - muhat)^2) + const, so the exact SE of mu is sqrt(s2/n).
            % The fixed step 1e-3 max(|mu|,1) inflated it by up to 4.5 at sd
            % 1e-4 (numerics review). Tolerance 2 %.
            z = randn(RandStream('mt19937ar', 'Seed', 1), 500, 1);
            for x = {z, 1e-4 * z, 1e4 + z}
                m = timeSeriesPreparation.tsmodels.tsFitArima(x{1}, 0, 0, 0);
                tc.verifyEqual(m.stdErr(1), sqrt(m.sigma2 / 500), 'RelTol', 0.02);
            end
        end

        function n006SeNearUnitRoot(tc)
            % Random walk fitted as AR(1): phi near 1. Oracle: the closed-
            % form exact AR(1) profile log-likelihood, second derivative by
            % central differences with step (1 - phi)/20 inside (-1, 1).
            y = cumsum(randn(RandStream('mt19937ar', 'Seed', 2), 3000, 1));
            m = timeSeriesPreparation.tsmodels.tsFitArima(y, 1, 0, 0, Constant = false);
            ph = m.ar; n = numel(y);
            prof = @(f) -n/2*log(((1-f^2)*y(1)^2 + sum((y(2:end) - f*y(1:end-1)).^2))/n) + 0.5*log(1-f^2);
            st = (1 - ph) / 20;
            d2 = (prof(ph + st) - 2*prof(ph) + prof(ph - st)) / st^2;
            tc.verifyEqual(m.stdErr(1), 1 / sqrt(-d2), 'RelTol', 0.2);
        end

        function n007DifferencedNearUnitRoot(tc)
            % I(2) data fitted with d = 1: the Hessian stencil reached the
            % sentinel branch, which indexed w with the mask of x and threw.
            x = cumsum(cumsum(randn(RandStream('mt19937ar', 'Seed', 3), 3000, 1)));
            m = timeSeriesPreparation.tsmodels.tsFitArima(x, 1, 1, 0, Constant = false);
            tc.verifyTrue(all(isfinite(m.stdErr)));
        end

        function n008CssSelectionScaleInvariant(tc)
            % With a common CSS conditioning the selected order cannot
            % depend on the unit of the data (invariant oracle).
            x = randn(RandStream('mt19937ar', 'Seed', 4), 240, 1);
            pq = zeros(3, 2); sc = [1e-3 1 1e3];
            for i = 1:3
                b = timeSeriesPreparation.tsmodels.tsAutoArima(sc(i) * x, 2, 2, 0, Method = "css");
                pq(i, :) = [b.p b.q];
            end
            tc.verifyEqual(pq(1, :), pq(2, :));
            tc.verifyEqual(pq(3, :), pq(2, :));
            y = randn(RandStream('mt19937ar', 'Seed', 5), 240, 1);
            b1 = timeSeriesPreparation.tsmodels.tsAutoSarima(y, [1 0 0], [1 0 0], 12, NStart = 1);
            b2 = timeSeriesPreparation.tsmodels.tsAutoSarima(1e-3 * y, [1 0 0], [1 0 0], 12, NStart = 1);
            tc.verifyEqual([b1.p b1.P], [b2.p b2.P]);
        end

        function n008CssConditionRecorded(tc)
            % The CSS model records its conditioning, and the leading
            % residuals of a CSS fit are no innovations: tsCheckResiduals
            % sets them NaN (S-003).
            x = filter(1, [1 -0.5], randn(RandStream('mt19937ar', 'Seed', 11), 300, 1));
            m = timeSeriesPreparation.tsmodels.tsFitArima(x, 2, 0, 1, Method = "css", Condition = 3);
            tc.verifyEqual(m.condition, 3);
            tc.verifyError(@() timeSeriesPreparation.tsmodels.tsFitArima(x, 2, 0, 1, ...
                Method = "css", Condition = 1), "timeSeriesPreparation:tsFitArima:badCondition");
        end

        function n016BootstrapPoolWithoutCssZeros(tc)
            % Gaussian innovations: the h = 24 bootstrap half-width equals
            % z se to Monte-Carlo accuracy. With the 13 CSS zeros in the pool
            % it was 0.905 of it. Tolerance 5 %.
            a = conv([1 -0.5], [1 zeros(1, 11) -0.4]);
            x = filter(1, a, randn(RandStream('mt19937ar', 'Seed', 6), 272, 1)); x = x(201:end);
            m = timeSeriesPreparation.tsmodels.tsFitSarima(x, [1 0 0], [1 0 0], 12);
            [~, se, lo, hi] = timeSeriesPreparation.tsmodels.tsForecast(m, 24, 0.05, ...
                Bootstrap = true, NBoot = 20000, Seed = 1);
            tc.verifyEqual(((hi(24) - lo(24)) / 2) / (1.959963984540054 * se(24)), 1, 'AbsTol', 0.05);
        end

        function l006ForecastVarianceClosedForm(tc)
            % Independent oracle (L-006): psi-weight variances in closed
            % form. Random walk se(h)^2 = h s2; AR(1) s2 (1 - phi^2h)/(1 - phi^2).
            s = RandStream('mt19937ar', 'Seed', 7);
            h = (1:30)';
            m = timeSeriesPreparation.tsmodels.tsFitArima(cumsum(randn(s, 300, 1)), 0, 1, 0);
            [~, se] = timeSeriesPreparation.tsmodels.tsForecast(m, 30);
            tc.verifyEqual(se.^2, h * m.sigma2, 'RelTol', 1e-12);
            m2 = timeSeriesPreparation.tsmodels.tsFitArima(filter(1, [1 -0.7], randn(s, 300, 1)), 1, 0, 0);
            [~, se2] = timeSeriesPreparation.tsmodels.tsForecast(m2, 30);
            tc.verifyEqual(se2.^2, m2.sigma2 * (1 - m2.ar.^(2*h)) / (1 - m2.ar^2), 'RelTol', 1e-12);
        end

        function s004ExactPointForecastFromKalmanState(tc)
            % AR(1) without constant, exact fit, last sample observed: the
            % h-step forecast is phi^h y(end) (the Kalman state equals the
            % last sample), independent of the CSS residual start.
            y = filter(1, [1 -0.7], randn(RandStream('mt19937ar', 'Seed', 12), 300, 1));
            m = timeSeriesPreparation.tsmodels.tsFitArima(y, 1, 0, 0, Constant = false);
            yh = timeSeriesPreparation.tsmodels.tsForecast(m, 5);
            tc.verifyEqual(yh(:), m.ar .^ (1:5)' * y(end), 'RelTol', 1e-12);
        end

        function s001PValuesClosedForm(tc)
            % Ljung-Box p = P(chi2_df > Q) = gammainc(Q/2, df/2, 'upper');
            % for df = 2 it is exp(-Q/2) (closed form).
            x = randn(RandStream('mt19937ar', 'Seed', 13), 200, 1);
            [Q, p] = timeSeriesPreparation.tsmodels.tsLjungBox(x, 2);
            tc.verifyEqual(p, exp(-Q / 2), 'RelTol', 1e-13);
        end

        function s008IntegerInputAsDouble(tc)
            % int16 data give the fit of the same values as double.
            xi = int16(round(100 * filter(1, [1 -0.6], randn(RandStream('mt19937ar', 'Seed', 9), 300, 1))));
            m1 = timeSeriesPreparation.tsmodels.tsFitArima(double(xi), 1, 0, 0);
            m2 = timeSeriesPreparation.tsmodels.tsFitArima(xi, 1, 0, 0);
            tc.verifyEqual(m2.ar, m1.ar, 'AbsTol', 1e-12);
            tc.verifyEqual(m2.sigma2, m1.sigma2, 'RelTol', 1e-12);
        end

        function n009SlopeJumpSigma(tc)
            % The slope-model jump is a difference of two extrapolated line
            % ends; its sigma is about 2 sigma sqrt(1/n1 + 1/n2). Oracle:
            % the empirical sd of the amplitude over 200 replicates
            % (sd of an sd about 5 %). Tolerance: ratio in [0.8, 1.25].
            s = RandStream('mt19937ar', 'Seed', 5);
            n1 = 150; K = 300; t = epochs(K);
            am = []; sg = [];
            for k = 1:200
                x = randn(s, K, 1); x(n1 + 1:end) = x(n1 + 1:end) + 10;
                [ev, info] = timeSeriesPreparation.qc.detectJumps(x, Epoch = t, Model = "slope", ...
                    Penalty = 60, MinSegment = 10);
                if isequal(info.changePoints{1}, n1 + 1)
                    am(end + 1, 1) = ev.amplitude; sg(end + 1, 1) = ev.sigma; %#ok<AGROW>
                end
            end
            tc.assertGreaterThan(numel(am), 150);
            tc.verifyGreaterThan(std(am) / mean(sg), 0.8);
            tc.verifyLessThan(std(am) / mean(sg), 1.25);
        end
    end

        function p002MaxSegmentConstrainedOptimum(tc)
            % P-002: with a finite MaxSegment the result is the exhaustive
            % optimum under both length bounds; Inf keeps the exact one.
            s = RandStream('mt19937ar', 'Seed', 21);
            for k = 1:40
                n = randi(s, [12 40]); m = randi(s, [2 4]); M = randi(s, [2 * m, n]);
                x = randi(s, [-3 3], n, 1) + rand(s) * randn(s, n, 1);
                [~, info] = timeSeriesPreparation.qc.detectJumps(x, Epoch = epochs(n), ...
                    Penalty = 2, MinSegment = m, MaxSegment = M);
                tc.verifyEqual(info.cost, exhaustiveLevel(x, 2, m, M), 'AbsTol', 1e-9 * max(1, abs(info.cost)));
            end
            tc.verifyError(@() timeSeriesPreparation.qc.detectJumps(x, Epoch = epochs(n), ...
                MinSegment = 3, MaxSegment = 5), "timeSeriesPreparation:detectJumps:inputRange");
        end
    end

    methods (Test, TestTags = {'robustness'})

        function n017JumpsQuantisedData(tc)
            % Quantised noise: the MAD of the differences is 0. The BIC
            % penalty must stay positive (it was 0: 50 change points in
            % pure noise).
            x = round(0.3 * randn(RandStream('mt19937ar', 'Seed', 6), 400, 1));
            [ev, info] = timeSeriesPreparation.qc.detectJumps(x, Epoch = epochs(400));
            tc.verifyGreaterThan(info.penalty, 0);
            tc.verifyLessThan(height(ev), 10);
        end

        function r004JumpsInfAsGap(tc)
            % One Inf sample hid a 10-sigma step (every cost became 0).
            x = randn(RandStream('mt19937ar', 'Seed', 7), 400, 1);
            x(201:end) = x(201:end) + 10; x(50) = Inf;
            [~, info] = timeSeriesPreparation.qc.detectJumps(x, Epoch = epochs(400));
            tc.verifyTrue(any(info.changePoints{1} == 201));
        end

        function r003HampelZeroSigmaFlagsNothing(tc)
            % Quantised data: most windows have MAD 0. A zero scale flags
            % nothing and scores NaN; MinSigma restores a detector.
            x = round(0.3 * randn(RandStream('mt19937ar', 'Seed', 3), 2000, 1));
            [mask, info] = timeSeriesPreparation.qc.hampel(x);
            tc.verifyLessThan(nnz(mask) / numel(mask), 0.01);
            tc.verifyTrue(all(isnan(info.score(info.sigma == 0))));
            x(1000) = 20;
            mask = timeSeriesPreparation.qc.hampel(x, MinSigma = 0.3);
            tc.verifyTrue(mask(1000));
            tc.verifyEqual(nnz(mask), 1);
        end

        function l001HampelMinSigmaFloor(tc)
            % L-001: MinSigma is a floor on the scale, never a cap. Oracle:
            % info.sigma = max(sigma without floor, MinSigma), sample by sample.
            x = randn(RandStream('mt19937ar', 'Seed', 14), 500, 1);
            [~, a] = timeSeriesPreparation.qc.hampel(x);
            [~, b] = timeSeriesPreparation.qc.hampel(x, MinSigma = 1);
            tc.verifyEqual(b.sigma, max(a.sigma, 1));
            tc.verifyEqual(b.score, abs(x - a.median) ./ max(a.sigma, 1));
        end

        function l001HampelEdgeWindows(tc)
            % L-001: an edge window is truncated, not padded with zeros.
            % Oracle: a hand median and MAD of the first h + 1 samples.
            x = randn(RandStream('mt19937ar', 'Seed', 15), 100, 1);
            [~, info] = timeSeriesPreparation.qc.hampel(x, Window = 7);
            for i = [1 2 3 98 99 100]
                w = x(max(1, i - 3):min(100, i + 3));
                tc.verifyEqual(info.median(i), median(w), 'AbsTol', 0);
                tc.verifyEqual(info.sigma(i), 1.4826 * median(abs(w - median(w))), 'RelTol', 1e-15);
            end
            x(1) = 50;
            mask = timeSeriesPreparation.qc.hampel(x, Window = 7);
            tc.verifyTrue(mask(1));
        end

        function l001HampelInfNeverEntersWindow(tc)
            % L-001: Inf is never flagged and never enters a window: the
            % neighbours' statistics equal those with NaN in its place.
            x = randn(RandStream('mt19937ar', 'Seed', 16), 300, 1);
            xi = x; xi(150) = Inf; xn = x; xn(150) = NaN;
            [mi, ii] = timeSeriesPreparation.qc.hampel(xi);
            [mn, in] = timeSeriesPreparation.qc.hampel(xn);
            tc.verifyFalse(mi(150));
            tc.verifyEqual(mi, mn);
            tc.verifyEqual(ii.median, in.median);
            tc.verifyEqual(ii.sigma, in.sigma);
        end

        function n018ImpulseScaleOverEvaluableSamples(tc)
            % sigma_c is the robust scale of c over the evaluable samples;
            % the L - 1 forced zeros made it 14 % low (L 121, K 1000).
            % Oracle: the correlation computed by hand.
            K = 1000; L = 121; h = sin(pi * (0:L - 1)' / L).^2;
            x = randn(RandStream('mt19937ar', 'Seed', 10), K, 1);
            [~, info] = timeSeriesPreparation.qc.detectImpulses(x, Epoch = epochs(K), Response = h);
            hz = h - mean(h); hn = hz / norm(hz);
            c = zeros(K - L + 1, 1);
            for k = 1:K - L + 1, c(k) = x(k:k + L - 1)' * hn; end
            tc.verifyEqual(info.sigmaCorr, 1.4826 * median(abs(c - median(c))), 'RelTol', 1e-12);
        end

        function r005InfIsAGapForImpulsesAndTemplates(tc)
            % Inf counts as a missing sample: the outputs equal those with
            % NaN in its place.
            x = randn(RandStream('mt19937ar', 'Seed', 17), 1000, 1);
            xi = x; xi(400) = Inf; xn = x; xn(400) = NaN;
            h = sin(pi * (0:29)' / 30).^2;
            [ei, ii] = timeSeriesPreparation.qc.detectImpulses(xi, Epoch = epochs(1000), Response = h);
            [en, in] = timeSeriesPreparation.qc.detectImpulses(xn, Epoch = epochs(1000), Response = h);
            tc.verifyEqual(ii.sigmaCorr, in.sigmaCorr);
            tc.verifyEqual(height(ei), height(en));
            r = 1.5e-10 * randn(RandStream('mt19937ar', 'Seed', 18), 1000, 3);
            ri = r; ri(400, 2) = -Inf; rn = r; rn(400, 2) = NaN;
            t = datetime(2020, 1, 4, 'TimeZone', 'UTC') + seconds((0:999)');
            [~, ti] = timeSeriesPreparation.qc.detectTemplates(ri, Epoch = t, Satellite = "D");
            [~, tn] = timeSeriesPreparation.qc.detectTemplates(rn, Epoch = t, Satellite = "D");
            tc.verifyEqual(ti.thruster.score, tn.thruster.score);
        end

        function n019TemplateScoreClaim(tc)
            % A median thruster event in noise 1.5e-10 scores about the
            % matched-filter SNR |h|/sigma = 314 (the help said 100).
            b = timeSeriesPreparation.qc.templateBank();
            r = 1.5e-10 * randn(RandStream('mt19937ar', 'Seed', 9), 3000, 3);
            r(1440:1560, :) = r(1440:1560, :) + b.thruster.D;
            t = datetime(2020, 1, 4, 'TimeZone', 'UTC') + seconds((0:2999)');
            [~, info] = timeSeriesPreparation.qc.detectTemplates(r, Epoch = t, Satellite = "D");
            tc.verifyEqual(info.thruster.score(1500), norm(b.thruster.D, 'fro') / 1.5e-10, 'RelTol', 0.15);
        end

        function r010AcfPacfMaxLagZero(tc)
            % MaxLag 0 is accepted by the help: rho(0) = 1.
            x = randn(RandStream('mt19937ar', 'Seed', 10), 20, 1);
            tc.verifyEqual(timeSeriesPreparation.tsmodels.tsAcf(x, 0), 1, 'AbsTol', 1e-15);
            tc.verifyWarningFree(@() timeSeriesPreparation.tsmodels.tsPacf(x, 0));
        end

        function r008ConstantDataRefused(tc)
            tc.verifyError(@() timeSeriesPreparation.tsmodels.tsFitArima(ones(50, 1), 1, 0, 0), ...
                "timeSeriesPreparation:tsFitArima:constantData");
        end

        function r011DlyapUnstableRefused(tc)
            % |eig(T)| >= 1 has no stationary solution; the Kronecker solve
            % returned -4.76 for T = 1.1 without a warning.
            tc.verifyError(@() timeSeriesPreparation.internal.dlyap(1.1, 1, 1e-14, 60), ...
                "timeSeriesPreparation:dlyap:unstable");
        end

        function r006ShortSeriesDocumentedRefusal(tc)
            % 15 rows: the automatic block length refuses with the
            % identifier that the ERRORS sections now list.
            s = RandStream('mt19937ar', 'Seed', 6);
            Z = randn(s, 15, 1); P = 1 + 0.5 * Z + 0.1 * randn(s, 15, 1);
            tc.verifyError(@() timeSeriesPreparation.regressDrivers(P, Z, NBoot = 50), ...
                "timeSeriesPreparation:blockLength:tooShort");
            tc.verifyError(@() timeSeriesPreparation.partialCorrelation(randn(s, 15, 3), NBoot = 50), ...
                "timeSeriesPreparation:blockLength:tooShort");
        end
    end

    methods (Test, TestTags = {'reference'})

        function n010Spec2acvRstdCalibrated(tc)
            % Monte Carlo of the help's own model: PSD bins S0 chi2_nu/nu,
            % independent. Rstd(0) must equal the std of R(0) over
            % realisations, unsmoothed, boxcar-smoothed and interpolated
            % (2.1.0: ratios 1, 3.3 and about 2). 1000 replicates: MC error
            % of an std about 2.2 %, plug-in bias 1.6 %; tolerance 0.10.
            sR = RandStream('mt19937ar', 'Seed', 1);
            f = (0:512)'; S0 = 1 ./ (1 + (f/20).^4); nu = 64; nRep = 1000;
            cfgs = {{}, {"Smooth", "boxcar", "SmoothWidth", 10}, {"InterpFactor", 4}};
            for c = 1:numel(cfgs)
                R0 = zeros(nRep, 1); sd = zeros(nRep, 1);
                for r = 1:nRep
                    Sh = S0 .* sum(randn(sR, numel(f), nu).^2, 2) / nu;
                    [R, ~, nfo] = timeSeriesPreparation.spectral.spec2acv(f, Sh, "DOF", nu, cfgs{c}{:});
                    R0(r) = R(1); sd(r) = nfo.Rstd(1);
                end
                tc.verifyEqual(std(R0) / mean(sd), 1, 'AbsTol', 0.10, sprintf('configuration %d', c));
            end
        end

        function n013WelchDofWithOverlap(tc)
            % EDOF by definition: for white noise P/S ~ chi2_nu/nu, so
            % nu = 2/var(P/S). Welch (1967) predicts 2K/1.05 (Hann 50 %)
            % and 2K/1.9 (75 %). About 4700 bins; tolerance 15 %.
            sW = RandStream('mt19937ar', 'Seed', 2);
            for ov = [0.5 0.75]
                vals = [];
                for r = 1:40
                    spec = timeSeriesPreparation.spectral.powerSpectrum(1, randn(sW, 8192, 1), ...
                        SegmentLength = 256, Overlap = ov, Detrend = "none");
                    vals = [vals; spec.power(5:end-5) / 2]; %#ok<AGROW>
                end
                tc.verifyEqual(spec.dof, 2 / var(vals), 'RelTol', 0.15, sprintf('overlap %.2f', ov));
            end
        end

        function n014Arma2psdVarianceOneSided(tc)
            % info.variance is the one-sided trapz whatever Sided is, and
            % it is close to the ARMA(1,1) variance (1 + 2 phi theta +
            % theta^2)/(1 - phi^2) (grid error below 1e-3 here).
            [~, ~, i1] = timeSeriesPreparation.spectral.arma2psd([1 0.3], [1 -0.8], 400, Sided = "one", NFreq = 8192);
            [~, ~, i2] = timeSeriesPreparation.spectral.arma2psd([1 0.3], [1 -0.8], 400, Sided = "two", NFreq = 8192);
            tc.verifyEqual(i2.variance, i1.variance, 'RelTol', 1e-14);
            tc.verifyEqual(i1.variance, (1 + 2*0.8*0.3 + 0.09) / (1 - 0.64), 'RelTol', 1e-3);
        end

        function n015SynthDcBin(tc)
            % White noise sigma^2 = 1 at Fs = 1 (one-sided PSD 2): the mean
            % of N samples has variance 1/N. The DC bin had double power.
            x = timeSeriesPreparation.spectral.synthTimeSeries("psd", [0; 0.5], [2; 2], 1, 64, ...
                NColumns = 20000, Seed = 1);
            tc.verifyEqual(var(mean(x, 1)), 1/64, 'RelTol', 0.05);
            tc.verifyEqual(mean(var(x, 1, 1)), 1 - 1/64, 'RelTol', 0.02);
        end

        function s006AllanRileyDefinition(tc)
            % Riley (NIST SP 1065): overlapping AVAR from M frequency points,
            % 1/(2 m^2 (M-2m+1)) sum_j (sum y(j+m:j+2m-1) - sum y(j:j+m-1))^2,
            % for m <= M/2, by hand.
            M = 10; y = randn(RandStream('mt19937ar', 'Seed', 4), M, 1); m = (1:5)';
            [tau, avar] = timeSeriesPreparation.spectral.allanVariance(y, 1, m);
            ref = zeros(5, 1);
            for k = 1:5
                mm = m(k); J = M - 2*mm + 1;
                for j = 1:J
                    ref(k) = ref(k) + (sum(y(j+mm:j+2*mm-1)) - sum(y(j:j+mm-1)))^2;
                end
                ref(k) = ref(k) / (2 * mm^2 * J);
            end
            tc.verifyEqual(numel(tau), 5);
            tc.verifyEqual(avar, ref, 'RelTol', 1e-12);
        end

        function r007AllanClassInvariant(tc)
            % The AVAR of the same numbers does not depend on the class.
            sA = RandStream('mt19937ar', 'Seed', 5);
            x = 1 + 0.01 * randn(sA, 1e5, 1); m = [1 10 100]';
            [~, ad] = timeSeriesPreparation.spectral.allanVariance(x, 10, m);
            [~, as] = timeSeriesPreparation.spectral.allanVariance(single(x), 10, m);
            tc.verifyEqual(double(as), ad, 'RelTol', 1e-3);
            xi = int16(round(1000 + 10 * randn(sA, 2000, 1)));
            [~, aid] = timeSeriesPreparation.spectral.allanVariance(double(xi), 1, [1 10]');
            [~, ai] = timeSeriesPreparation.spectral.allanVariance(xi, 1, [1 10]');
            tc.verifyEqual(double(ai), aid, 'RelTol', 1e-12);
        end

        function n012DdfLowFrequency(tc)
            % The derivative kernels reproduce i 2 pi f and (i 2 pi f)^2
            % times the filter response to 1e-12 at 1e-3 and 1e-2 Hz (the
            % claim as restricted in 2.2.0), and the ddF taps sum to 0 up to
            % rounding, so a constant has no second derivative.
            for p = ["ACC" "KBR"]
                k = timeSeriesPreparation.crnKernel(p);
                tc.verifyLessThan(abs(sum(k.ddF)), eps(max(abs(k.ddF))) * numel(k.ddF));
                t = k.lags / k.fs;
                for f = [1e-3 1e-2]
                    e = exp(-2i * pi * f * t);
                    G = sum(k.F .* e);
                    tc.verifyLessThan(abs(sum(k.ddF .* e) / ((2i * pi * f)^2 * G) - 1), 1e-12);
                end
            end
        end

        function l003CrnApplySecondDerivative(tc)
            % L-003: Derivative = 2 of an in-band sinusoid is -(2 pi f)^2 G
            % sin, G the filter gain at f; on an offset of 2.2e5 (an LRI
            % range) the window-centre subtraction (S-005) keeps it.
            k = timeSeriesPreparation.crnKernel("ACC");
            f = 0.01;
            t = (0:6000 - 1)' / 10;
            G = sum(k.F .* cos(2 * pi * f * k.lags / k.fs));
            tn = int64(0:5999)' * int64(1e8);
            out = timeSeriesPreparation.crnApply(arcOf(tn, 2.2e5 + sin(2 * pi * f * t), "ACC1A", "m"), k, Derivative = 2);
            in = ~isnan(out.obs);
            tc.verifyEqual(out.obs(in), -(2 * pi * f)^2 * G * sin(2 * pi * f * t(in)), ...
                "AbsTol", 1e-9 * (2 * pi * f)^2);
        end

        function l005FilledSamplesAreNoSupport(tc)
            % A filled sample is no measurement (CONCEPT 5.2): every crnApply
            % output whose window holds it is NaN and in layer crnWindow,
            % and align does not interpolate across it.
            phi = 0.9; N = 3000;
            x = filter(1, [1 -phi], randn(RandStream('mt19937ar', 'Seed', 3), N + 500, 1));
            x = x(501:end); x(1500) = NaN;
            model = struct("acv", phi .^ (0:50)' / (1 - phi^2), "dt", 0.1, "mu", 0);
            t = int64(0:N - 1)' * int64(1e8);
            filled = timeSeriesPreparation.fill(arcOf(t, x, "ACT1A", "m/s2"), Method = "collocation", ...
                Model = model, MaxGap = 1);
            tc.assertTrue(filled.filled(1500));
            k = timeSeriesPreparation.crnKernel("ACC");
            out = timeSeriesPreparation.crnApply(filled, k);
            rows = 1500 - k.Nh:1500 + k.Nh;
            tc.verifyTrue(all(isnan(out.obs(rows))));
            tc.verifyTrue(all(out.layers.crnWindow(rows)));
            obs = arcOf(t(1495:1505), zeros(11, 1), "ACT1A", "m/s2");
            al = timeSeriesPreparation.align(obs, filled, MaxGap = 0.15);
            tc.verifyTrue(isnan(al.obs(6)));
        end

        function r001RefillKeepsRealSamples(tc)
            % A second fill on a two-axis arc must not overwrite real
            % samples of one axis in the rows filled on the other.
            s = RandStream("mt19937ar", "Seed", 1);
            phi = [0.6 0.3]; X = zeros(300, 2);
            for j = 1:2
                x = filter(1, [1 -phi(j)], randn(s, 800, 1)); X(:, j) = x(501:end);
            end
            X0 = X; X(40:44, 1) = NaN; X(250:255, 2) = NaN;
            L = 30;
            model = struct("acv", [phi(1).^(0:L)' / (1 - phi(1)^2), phi(2).^(0:L)' / (1 - phi(2)^2)], ...
                "dt", 1, "mu", [0 0]);
            arc = arcOf(int64(0:299)' * int64(1e9), X, "ACT1B", "m/s2");
            once = timeSeriesPreparation.fill(arc, Method = "collocation", Model = model, MaxGap = 10);
            twice = timeSeriesPreparation.fill(once, Method = "collocation", Model = model, MaxGap = 10);
            tc.verifyEqual(twice.obs(40:44, 2), X0(40:44, 2));
            tc.verifyEqual(twice.obs(250:255, 1), X0(250:255, 1));
            tc.verifyEqual(twice.obs, once.obs);
        end

        function r002IllConditionedAcvNamed(tc)
            % The exact ACV of CRN-filtered white noise at 1 Hz is an
            % autocovariance with cond ~1e18: fill must not call it "not an
            % autocovariance" (notPositiveDefinite).
            k = timeSeriesPreparation.crnKernel("ACC");
            acf = conv(k.F, flipud(k.F)); Nf = numel(k.F);
            acv = acf(Nf + 10 * (0:100)'); acv = acv / acv(1);
            x = randn(RandStream("mt19937ar", "Seed", 2), 600, 1); x(300:304) = NaN;
            arc = arcOf(int64(0:599)' * int64(1e9), x, "ACT1B", "m/s2");
            model = struct("acv", acv, "dt", 1, "mu", 0);
            try
                timeSeriesPreparation.fill(arc, Method = "collocation", Model = model, MaxGap = 10);
                id = "";
            catch me
                id = string(me.identifier);
            end
            tc.verifyNotEqual(id, "timeSeriesPreparation:fill:notPositiveDefinite");
        end

        function l002BootstrapBlockStartsUniform(tc)
            % L-002: block starts are uniform on 1..N-b+1, the last start
            % included, and each block is b consecutive rows. x = 1:N, so a
            % replicate shows its starts. 400 replicates x 10 blocks over
            % 91 starts: chi-square with 90 df, 99.9 % point 137.2.
            N = 100; b = 10;
            [~, info] = timeSeriesPreparation.bootstrap((1:N)', @(z) z', NBoot = 400, BlockLength = b);
            R = info.replicates;
            st = R(:, 1:b:end);
            tc.verifyEqual(R - repelem(st, 1, b), repmat(0:b-1, 400, N/b));
            c = histcounts(st(:), 0.5:1:N - b + 1.5);
            tc.verifyEqual([min(st(:)) max(st(:))], [1 N - b + 1]);
            e = numel(st) / (N - b + 1);
            tc.verifyLessThan(sum((c - e).^2 / e), 137.2);
        end

        function l002BootstrapReproducesItsDocumentedStream(tc)
            % L-002: replicate r draws ceil(N/b) starts from substream r of
            % mrg32k3a seeded by stageSeed(Stage, Seed); sigma is the
            % N-1 standard deviation of the replicates; the automatic block
            % length is the ceiling of the Politis-White rule.
            x = filter(1, [1 -0.5], randn(RandStream('mt19937ar', 'Seed', 19), 503, 1));
            [~, info] = timeSeriesPreparation.bootstrap(x, @(z) mean(z, 1), NBoot = 50, Seed = 3, Stage = "probe");
            b = info.blockLength;
            tc.verifyEqual(b, ceil(timeSeriesPreparation.internal.blockLength(x)));
            s = RandStream("mrg32k3a", "Seed", timeSeriesPreparation.internal.stageSeed("probe", 3));
            nb = ceil(503 / b);
            for r = [1 2 50]
                s.Substream = r;
                idx = reshape((randi(s, 503 - b + 1, nb, 1) + (0:b-1))', [], 1);
                tc.verifyEqual(info.replicates(r), mean(x(idx(1:503))), 'RelTol', 1e-15);
            end
            v = info.replicates;
            tc.verifyEqual(info.sigma, sqrt(sum((v - mean(v)).^2) / 49), 'RelTol', 1e-13);
        end

        function l007BootstrapAr1MeanSigma(tc)
            % L-007 (tolerance at the claim). (bootstrap help ACCURACY): sigma of the mean of an AR(1)
            % (phi 0.5, N 4000), automatic block, gives sigma/se in 0.85-1.16, mean 0.96.
            % Oracle: exact standard error of the mean of a stationary AR(1) with unit
            % innovation variance (closed form, independent of the code):
            %   var(mean) = (N + 2 sum_{k=1}^{N-1} (N-k) phi^k) / ((1-phi^2) N^2).
            % Python prototype of the documented algorithm (60 realisations, NBoot 300):
            % mean ratio 0.968, sd 0.060. With R = 40 the mean ratio has sd ~0.01;
            % band [0.92, 1.01] is ~3 sigma about the claimed 0.96.
            s = RandStream('mt19937ar', 'Seed', 1);
            phi = 0.5; N = 4000; R = 40; burn = 200;
            k = (1:N-1)';
            se = sqrt((N + 2 * sum((N - k) .* phi.^k)) / (1 - phi^2)) / N;
            ratio = zeros(R, 1);
            b = zeros(R, 1);
            for r = 1:R
                x = filter(1, [1 -phi], randn(s, N + burn, 1));
                x = x(burn+1:end);
                [~, info] = timeSeriesPreparation.bootstrap(x, @(z) mean(z, 1, 'omitnan'), NBoot = 300, Seed = r);
                ratio(r) = info.sigma / se;
                b(r) = info.blockLength;
            end
            m = mean(ratio);
            sm = std(ratio) / sqrt(R);
            tc.verifyGreaterThan(m, 0.92);
            tc.verifyLessThan(m, 1.01);
        end

        function l007RegressDriversPersistentDriver(tc)
            % L-007 (tolerance at the claim). Former defect probe (finding: bootstrap slope sigma optimistic for a persistent
            % driver). Monte Carlo: unconditional scatter of the OLS slope over many
            % realisations (cheap closed-form slope, independent of the toolbox) vs
            % the mean bootstrap sigma returned by regressDrivers.
            % Setup: n = 600 rows, driver AR(1) phi 0.99 (beta'-like), errors AR(1)
            % phi 0.9 with unit variance, slope 0.3.
            % Python prototype of the documented algorithm: ratio 0.79 +- 0.05
            % (n 600), 0.86 (n 2000); fixed block 100 gives 0.93; white errors 0.88.
            % Uncertainty of the ratio here: sdTrue 1.6 % (2000 fits), mean sigma ~2 %
            % (40 calls) -> about 2.6 %. Passes once sigma is within 10 % of the truth.
            s = RandStream('mt19937ar', 'Seed', 2);
            n = 600; phiZ = 0.99; phiE = 0.9; burn = 1000;
            Rtrue = 2000; Rboot = 40;
            slope = zeros(Rtrue, 1);
            for r = 1:Rtrue
                [z, e] = drawPair(s, n, phiZ, phiE, burn);
                y = 2 + 0.3 * z + e;
                zc = z - mean(z);
                slope(r) = (zc' * (y - mean(y))) / (zc' * zc);
            end
            sdTrue = std(slope);
            sig = zeros(Rboot, 1);
            for r = 1:Rboot
                [z, e] = drawPair(s, n, phiZ, phiE, burn);
                res = timeSeriesPreparation.regressDrivers(2 + 0.3 * z + e, z, NBoot = 200, Seed = r);
                sig(r) = res.sigma(2, 1);
            end
            ratio = mean(sig) / sdTrue;
            tc.verifyGreaterThan(ratio, 0.9);
        end

        function l007RegressDriversWhite(tc)
            % L-007 (tolerance at the claim). (regressDrivers help ACCURACY): white errors, white driver,
            % bootstrap slope sigma within 0.86-1.21 of the OLS sigma (100 NumPy
            % realisations of 600 rows). Oracle: unconditional scatter of the OLS slope
            % (2000 closed-form fits). Python prototype: ratio 0.98 +- 0.03.
            % Band [0.90, 1.08]: ~3 combined sigma about 0.98.
            s = RandStream('mt19937ar', 'Seed', 3);
            n = 600; Rtrue = 2000; Rboot = 40;
            slope = zeros(Rtrue, 1);
            for r = 1:Rtrue
                z = randn(s, n, 1); y = 2 + 0.3 * z + randn(s, n, 1);
                zc = z - mean(z);
                slope(r) = (zc' * (y - mean(y))) / (zc' * zc);
            end
            sdTrue = std(slope);
            sig = zeros(Rboot, 1);
            for r = 1:Rboot
                z = randn(s, n, 1); y = 2 + 0.3 * z + randn(s, n, 1);
                res = timeSeriesPreparation.regressDrivers(y, z, NBoot = 200, Seed = r);
                sig(r) = res.sigma(2, 1);
            end
            ratio = mean(sig) / sdTrue;
            tc.verifyGreaterThan(ratio, 0.90);
            tc.verifyLessThan(ratio, 1.08);
        end

        function l007PartialCorrelationSigma(tc)
            % Uncertainty probe: bootstrap sigma of a partial correlation vs the
            % Monte-Carlo scatter of r12.3 over 2000 iid realisations. The truth is
            % computed independently as the correlation of the residuals of columns
            % 1 and 2 each regressed (with constant) on column 3.
            % iid rows: block length ~1-2, so the MBB should be near unbiased
            % (expected ratio ~0.97-1.0). Band [0.90, 1.08].
            s = RandStream('mt19937ar', 'Seed', 4);
            n = 500; Rtrue = 2000; Rboot = 30;
            rt = zeros(Rtrue, 1);
            for r = 1:Rtrue
                X = threeCols(s, n);
                A = [ones(n, 1), X(:, 3)];
                e1 = X(:, 1) - A * (A \ X(:, 1));
                e2 = X(:, 2) - A * (A \ X(:, 2));
                rt(r) = (e1' * e2) / sqrt((e1' * e1) * (e2' * e2));
            end
            sdTrue = std(rt);
            sig = zeros(Rboot, 1);
            for r = 1:Rboot
                X = threeCols(s, n);
                res = timeSeriesPreparation.partialCorrelation(X, NBoot = 200, Seed = r);
                sig(r) = res.sigma(1, 2);
            end
            ratio = mean(sig) / sdTrue;
            tc.verifyGreaterThan(ratio, 0.90);
            tc.verifyLessThan(ratio, 1.08);
        end

        function l007CorrelateSigmaLag0(tc)
            % L-007 (tolerance at the claim). (correlate help ACCURACY): bootstrap sigma of a lag-0
            % correlation within 0.90-1.10 of (1 - r^2)/sqrt(n). Oracle: Monte-Carlo
            % scatter of corr over 2000 iid realisations (independent, plain formula).
            % White pairs, white model, n 1000, rho 0.3. Band [0.92, 1.06] for the
            % mean ratio over 25 calls.
            s = RandStream('mt19937ar', 'Seed', 5);
            n = 1000; rho = 0.3; Rtrue = 2000; Rboot = 25;
            rt = zeros(Rtrue, 1);
            for r = 1:Rtrue
                d = randn(s, n, 1); x = rho * d + sqrt(1 - rho^2) * randn(s, n, 1);
                c = corrcoef(x, d); rt(r) = c(1, 2);
            end
            sdTrue = std(rt);
            aux = struct("obsNames", {{'lin_accl_x'}}, "variableNames", {{'lin_accl_x'}}, ...
                "variableFieldNames", {{'lin_accl_x'}}, "variableUnits", struct("lin_accl_x", "m/s2"), ...
                "fileName", "ACT1B_2020-01-01_C_04.txt", "product", "ACT1B");
            t = int64(0:n-1)' * int64(1e9);
            white = struct("a", 1, "b", 1, "mu", 0);
            sig = zeros(Rboot, 1);
            for r = 1:Rboot
                d = randn(s, n, 1); x = rho * d + sqrt(1 - rho^2) * randn(s, n, 1);
                arc = timeSeriesPreparation.Arc(t, x, aux);
                drv = timeSeriesPreparation.drivers(arc, struct("name", "d", "t", t, "value", d, "unit", "1"));
                res = timeSeriesPreparation.correlate(arc, drv, white, 0, AcfLags = 0, BootLags = 0, NBoot = 200, Seed = r);
                sig(r) = res.boot.sigma(1);
            end
            ratio = mean(sig) / sdTrue;
            tc.verifyGreaterThan(ratio, 0.92);
            tc.verifyLessThan(ratio, 1.06);
        end

        function l007NoisePsdBias(tc)
            % L-007 (tolerance at the claim). (noise help: "psd" sigma2 bias about -1/dof, dof about
            % 2 WelchAverages, i.e. about -1.6 % at 32 averages). AR(1) phi 0.5,
            % unit innovations, N 16384 at 1 Hz, 10 realisations.
            % Per-realisation scatter ~1.6 % (sample variance + log-periodogram
            % average), mean over 10 0.35 % (measured 0.980 +- 0.0035, claim
            % 0.984). Band [0.97, 0.995], about 3 sigma about both.
            s = RandStream('mt19937ar', 'Seed', 8);
            N = 16384; R = 10;
            aux = struct("obsNames", {{'lin_accl_x'}}, "variableNames", {{'lin_accl_x'}}, ...
                "variableFieldNames", {{'lin_accl_x'}}, "variableUnits", struct("lin_accl_x", "m/s2"), ...
                "fileName", "ACT1B_2020-01-01_C_04.txt", "product", "ACT1B");
            t = int64(0:N-1)' * int64(1e9);
            s2 = zeros(R, 1);
            for r = 1:R
                x = filter(1, [1 -0.5], randn(s, N + 200, 1)); x = x(201:end);
                nm = timeSeriesPreparation.noise(timeSeriesPreparation.Arc(t, x, aux), [1 0], ...
                    Method = "psd", WelchAverages = 32, MaxLag = 5);
                s2(r) = nm.sigma2;
            end
            tc.verifyGreaterThan(mean(s2), 0.97);
            tc.verifyLessThan(mean(s2), 0.995);
        end

        function n011HampelFalseAlarmRate(tc)
            % Gaussian noise, Threshold 4, Window 61: about 5e-4 false
            % alarms per sample (the help's corrected rate). 2e5 samples:
            % about 100 expected; band [2.5e-4, 1e-3].
            x = randn(RandStream('mt19937ar', 'Seed', 20), 2e5, 1);
            r = nnz(timeSeriesPreparation.qc.hampel(x)) / numel(x);
            tc.verifyGreaterThan(r, 2.5e-4);
            tc.verifyLessThan(r, 1e-3);
        end
    end
end

% ------------------------------------------------------------------------

function y = ma2Series()
% 1000 samples of an MA(2), theta = [1.0 0.5], driven by lcg(1002, 777).
    e = lcg(1002, 777);
    y = e(3:end) + 1.0*e(2:end-1) + 0.5*e(1:end-2);
end

function u = lcg(n, seed)
% Park-Miller minimal standard LCG, exact in double, mapped to zero mean and
% unit variance; reproduced bit for bit in Python for the oracle.
    a = 16807; m = 2147483647; s = seed; u = zeros(n, 1);
    for t = 1:n
        s = mod(a*s, m); u(t) = s;
    end
    u = (u/m - 0.5)*sqrt(12);
end

function arc = arcOf(t, X, product, unit)
% An arc of PRODUCT with columns c1..cM in UNIT on int64 GPS-ns epochs t.
    M = size(X, 2);
    names = cellstr("c" + (1:M));
    units = cell2struct(repmat({char(unit)}, M, 1), names, 1);
    aux = struct("obsNames", {names}, "variableNames", {names}, ...
        "variableFieldNames", {names}, "variableUnits", units, ...
        "fileName", product + "_2020-01-01_C_04.txt", "product", product);
    arc = timeSeriesPreparation.Arc(t, X, aux);
end

function [z, e] = drawPair(s, n, phiZ, phiE, burn)
% Driver AR(1) phiZ (unit innovations) and error AR(1) phiE scaled to unit variance.
    z = filter(1, [1 -phiZ], randn(s, n + burn, 1));
    z = z(burn+1:end);
    e = filter(1, [1 -phiE], randn(s, n + burn, 1)) * sqrt(1 - phiE^2);
    e = e(burn+1:end);
end

function X = threeCols(s, n)
% Three correlated Gaussian columns: x3 drives x1 and x2, plus a direct x1-x2 link.
    x3 = randn(s, n, 1);
    x1 = 0.6 * x3 + randn(s, n, 1);
    x2 = 0.5 * x3 + 0.3 * x1 + randn(s, n, 1);
    X = [x1, x2, x3];
end

function t = epochs(K)
% K epochs at 1 Hz, UTC.
    t = datetime(2020, 1, 1, 'TimeZone', 'UTC') + seconds((0:K - 1)');
end

function F = exhaustiveLevel(x, beta, m, M)
% Exhaustive optimal partitioning of sum RSS + beta * (change points),
% segments of m to M samples (M = Inf if omitted), RSS about the segment mean.
    if nargin < 4, M = Inf; end
    n = numel(x);
    Fv = inf(n + 1, 1); Fv(1) = -beta;
    for t = m:n
        best = inf;
        for tau = max(0, t - M):t - m
            if isinf(Fv(tau + 1)), continue; end
            seg = x(tau + 1:t);
            v = Fv(tau + 1) + sum((seg - mean(seg)).^2) + beta;
            if v < best, best = v; end
        end
        Fv(t + 1) = best;
    end
    F = Fv(n + 1);
end
