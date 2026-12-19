classdef TestReadabilityTsmodels < matlab.unittest.TestCase
%TESTREADABILITYTSMODELS  Regression tests for the readability review of 2.2.1 in +tsmodels.
%
%   DESCRIPTION
%     The readability review of release 2.2.1 (2026-12-05) renamed options
%     of +tsmodels (deprecated aliases kept until 3.0.0) and listed six
%     suspected logic defects. Release 2.3.0 fixes the confirmed ones. This
%     class holds one test per alias (the old name gives the result of the
%     new name; both given and different is refused) and one regression
%     test per suspect, each of which fails on the code of 2.2.1. Oracles:
%     hand computations (NumPy, recorded in the test), the definitions the
%     help states, and an independent normal quantile (erfcinv).
%
%   COVERAGE
%     contract    - aliases: tsFitArima and tsFitSarima Condition ->
%                   NCondition, tsPacf positional makePSD -> MakePSD, each
%                   with its aliasConflict refusal; tsAutoArima:noFit
%                   instead of an incidental MATLAB: error; the kept
%                   identifier tsDiff:negativeOrder.
%     robustness  - suspects: tsCheckResiduals of an exact-ML model with
%                   d > 0 (obs and resid lengths); tsFitSarima refuses Inf
%                   in a complete series; tsForecast refuses alpha outside
%                   (0, 1); tsAcf and tsLjungBox refuse a series without an
%                   observed sample.
%     reference   - suspects: tsLjungBox pairs residuals across a gap
%                   pairwise (hand value; Q depends on the gap length);
%                   the "yw" BIC uses its n - p likelihood terms; the
%                   first p "yw" residuals are no innovations in
%                   tsCheckResiduals.
%     precision   - the shared normal quantile (tsCheckResiduals' Q-Q
%                   abscissae) against -sqrt(2) erfcinv(2 p).
%
%   ---------------------------------------------------------------------
%   timeSeriesPreparation v4.0.1 | 2026-12-05 14:00 (CET, UTC+01:00) | Matthias Weigelt with the help of Claude Code (Anthropic)

    methods (Test, TestTags = {'contract'})

        function aliasConditionArima(tc)
            % The deprecated Condition gives the fit of NCondition.
            x = arSeries(1, 300);
            rng(7, "twister");
            mOld = timeSeriesPreparation.tsmodels.tsFitArima(x, 2, 0, 1, ...
                Method = "css", Condition = 3);
            rng(7, "twister");
            mNew = timeSeriesPreparation.tsmodels.tsFitArima(x, 2, 0, 1, ...
                Method = "css", NCondition = 3);
            tc.verifyEqual(mOld, mNew);
            tc.verifyEqual(mNew.condition, 3);
        end

        function aliasConflictArima(tc)
            x = arSeries(1, 300);
            tc.verifyError(@() timeSeriesPreparation.tsmodels.tsFitArima(x, 2, 0, 1, ...
                Method = "css", Condition = 3, NCondition = 4), ...
                "timeSeriesPreparation:tsFitArima:aliasConflict");
        end

        function aliasConditionSarima(tc)
            x = arSeries(2, 300);
            rng(8, "twister");
            mOld = timeSeriesPreparation.tsmodels.tsFitSarima(x, [1 0 0], [1 0 0], 4, ...
                Condition = 6, NStart = 1);
            rng(8, "twister");
            mNew = timeSeriesPreparation.tsmodels.tsFitSarima(x, [1 0 0], [1 0 0], 4, ...
                NCondition = 6, NStart = 1);
            tc.verifyEqual(mOld, mNew);
            tc.verifyEqual(mNew.condition, 6);
        end

        function aliasConflictSarima(tc)
            x = arSeries(2, 300);
            tc.verifyError(@() timeSeriesPreparation.tsmodels.tsFitSarima(x, [1 0 0], ...
                [1 0 0], 4, Condition = 6, NCondition = 7), ...
                "timeSeriesPreparation:tsFitSarima:aliasConflict");
        end

        function aliasMakePsdPacf(tc)
            % The positional makePSD gives the result of the option MakePSD;
            % the same value given both ways is no conflict.
            x = arSeries(3, 400); x([40:60 200:230]) = NaN;
            [pOld, lOld, cOld] = timeSeriesPreparation.tsmodels.tsPacf(x, 15, true);
            [pNew, lNew, cNew] = timeSeriesPreparation.tsmodels.tsPacf(x, 15, MakePSD = true);
            tc.verifyEqual({pOld, lOld, cOld}, {pNew, lNew, cNew});
            pBoth = timeSeriesPreparation.tsmodels.tsPacf(x, 15, true, MakePSD = true);
            tc.verifyEqual(pBoth, pNew);
            xc = arSeries(3, 400);           % complete: no nonPD warning
            tc.verifyEqual(timeSeriesPreparation.tsmodels.tsPacf(xc, 15, MakePSD = false), ...
                timeSeriesPreparation.tsmodels.tsPacf(xc, 15));
        end

        function aliasConflictPacf(tc)
            x = arSeries(3, 400);
            tc.verifyError(@() timeSeriesPreparation.tsmodels.tsPacf(x, 15, true, ...
                MakePSD = false), "timeSeriesPreparation:tsPacf:aliasConflict");
        end

        function autoArimaNoFit(tc)
            % A constant series has no likelihood for any order: every fit
            % fails and the grid search says so with its own identifier.
            tc.verifyError(@() timeSeriesPreparation.tsmodels.tsAutoArima(ones(30, 1), 1, 1, 0), ...
                "timeSeriesPreparation:tsAutoArima:noFit");
        end

        function diffIdentifierKept(tc)
            % The message was rewritten; the identifier is unchanged.
            tc.verifyError(@() timeSeriesPreparation.tsmodels.tsDiff((1:5)', -1), ...
                "timeSeriesPreparation:tsDiff:negativeOrder");
            tc.verifyError(@() timeSeriesPreparation.tsmodels.tsDiff((1:5)', 5), ...
                "timeSeriesPreparation:tsDiff:tooShort");
        end
    end

    methods (Test, TestTags = {'robustness'})

        function checkResidualsExactWithDifferencing(tc)
            % Suspect 1: model.obs of tsFitArima is (N,1) on x, resid is
            % (N-d,1). 2.2.1 failed in obs & isfinite(e) (sizes differ).
            x = cumsum(arSeries(4, 300));
            m = timeSeriesPreparation.tsmodels.tsFitArima(x, 1, 1, 0);
            tc.assertSize(m.obs, [300 1]);
            out = timeSeriesPreparation.tsmodels.tsCheckResiduals(m, 10);
            tc.verifySize(out.resid, [299 1]);
            tc.verifyTrue(all(isfinite(out.resid)));
            % Same numbers as a model whose mask is already aligned.
            mAligned = m; mAligned.obs = m.obs(2:end);
            tc.verifyEqual(out, timeSeriesPreparation.tsmodels.tsCheckResiduals(mAligned, 10));
        end

        function sarimaInfRefusedInCompleteSeries(tc)
            % Suspect 3: 2.2.1 checked Inf only when x had NaN gaps.
            x = arSeries(5, 200); x(100) = Inf;
            tc.verifyError(@() timeSeriesPreparation.tsmodels.tsFitSarima(x, [1 0 0], ...
                [0 0 0], 1), "timeSeriesPreparation:tsFitSarima:badData");
            tc.verifyError(@() timeSeriesPreparation.tsmodels.tsFitSarima(x, [1 0 0], ...
                [0 0 0], 1, Method = "exact"), "timeSeriesPreparation:tsFitSarima:badData");
        end

        function forecastAlphaOutsideUnitIntervalRefused(tc)
            % Suspect 4: alpha <= 0 or >= 1 gave complex or infinite bounds.
            m = timeSeriesPreparation.tsmodels.tsFitArima(arSeries(6, 200), 1, 0, 0, ...
                Method = "css");
            for alpha = [0 1 1.5 -0.1 NaN]
                tc.verifyError(@() timeSeriesPreparation.tsmodels.tsForecast(m, 5, alpha), ...
                    "timeSeriesPreparation:tsForecast:badAlpha", "alpha = " + alpha);
            end
            [~, ~, lo0, hi0] = timeSeriesPreparation.tsmodels.tsForecast(m, 5);
            [~, ~, lo1, hi1] = timeSeriesPreparation.tsmodels.tsForecast(m, 5, []);
            [~, ~, lo2, hi2] = timeSeriesPreparation.tsmodels.tsForecast(m, 5, 0.05);
            tc.verifyEqual({lo1, hi1}, {lo0, hi0});
            tc.verifyEqual({lo2, hi2}, {lo0, hi0});
        end

        function acfWithoutObservedSampleRefused(tc)
            % Suspect 6: an all-NaN x gave mu = NaN and conf = Inf.
            tc.verifyError(@() timeSeriesPreparation.tsmodels.tsAcf(NaN(10, 1)), ...
                "timeSeriesPreparation:tsAcf:noData");
            tc.verifyError(@() timeSeriesPreparation.tsmodels.tsAcf(zeros(0, 1)), ...
                "timeSeriesPreparation:tsAcf:noData");
            tc.verifyError(@() timeSeriesPreparation.tsmodels.tsLjungBox(NaN(10, 1), 3), ...
                "timeSeriesPreparation:tsLjungBox:noData");
        end
    end

    methods (Test, TestTags = {'reference'})

        function ljungBoxPairwiseAcrossGap(tc)
            % Suspect 2: 2.2.1 deleted the NaN and paired the samples on both
            % sides of the gap as if adjacent (Q = 2.228216350257194). Hand
            % oracle (NumPy): mean of the 9 observed values removed, pairwise
            % ACF as tsAcf defines it, Q = N (N+2) sum r_k^2 / (N - k),
            % N = 9, L = 2, df = 2.
            e = [0.5 -1.2 0.8 NaN 1.1 -0.3 0.9 -0.7 0.2 1.5]';
            [Q, pValue, df] = timeSeriesPreparation.tsmodels.tsLjungBox(e, 2);
            tc.verifyEqual(Q, 3.1925226946787864, "RelTol", 1e-12);
            tc.verifyEqual(pValue, 0.20265275171557373, "RelTol", 1e-10);
            tc.verifyEqual(df, 2);
        end

        function ljungBoxDependsOnGapLength(tc)
            % Metamorphic: with pairwise lags a longer gap changes which
            % samples pair; deleting the NaN made Q blind to it. NumPy:
            % one missing epoch 3.1925226946787864, two 3.134538692967325.
            e1 = [0.5 -1.2 0.8 NaN 1.1 -0.3 0.9 -0.7 0.2 1.5]';
            e2 = [0.5 -1.2 0.8 NaN NaN 1.1 -0.3 0.9 -0.7 0.2 1.5]';
            Q1 = timeSeriesPreparation.tsmodels.tsLjungBox(e1, 2);
            Q2 = timeSeriesPreparation.tsmodels.tsLjungBox(e2, 2);
            tc.verifyEqual(Q2, 3.134538692967325, "RelTol", 1e-12);
            tc.verifyNotEqual(Q1, Q2);
        end

        function ywBicOnLikelihoodTerms(tc)
            % Suspect 5a: the "yw" log-likelihood has n - p terms; its BIC
            % used log(n) while the help (and CSS) use the likelihood count.
            x = arSeries(9, 400);
            m = timeSeriesPreparation.tsmodels.tsFitArima(x, 2, 0, 0, Method = "yw");
            tc.verifyEqual(m.bic, -2*m.logL + m.k*log(m.n - m.p), "AbsTol", 1e-9);
            tc.verifyEqual(m.aic, -2*m.logL + 2*m.k, "AbsTol", 1e-9);
        end

        function ywLeadingResidualsAreNoInnovations(tc)
            % Suspect 5b: the first p "yw" residuals are fixed at zero; 2.2.1
            % counted them as innovations in tsCheckResiduals.
            x = arSeries(10, 400);
            m = timeSeriesPreparation.tsmodels.tsFitArima(x, 2, 0, 0, Method = "yw");
            tc.assertEqual(m.resid(1:2), [0; 0]);
            out = timeSeriesPreparation.tsmodels.tsCheckResiduals(m, 10);
            tc.verifyTrue(all(isnan(out.resid(1:2))));
            tc.verifyTrue(all(isfinite(out.resid(3:end))));
            tc.verifyEqual(numel(out.qqSample), 398);
        end
    end

    methods (Test, TestTags = {'precision'})

        function sharedNormalQuantile(tc)
            % tsCheckResiduals' Q-Q abscissae come from the shared Acklam
            % quantile (moved to +tsmodels/private in 2.3.0); Acklam's
            % relative error is below 1.15e-9, so |z| < 4 agrees to 1e-8.
            m = timeSeriesPreparation.tsmodels.tsFitArima(arSeries(11, 500), 1, 0, 0);
            out = timeSeriesPreparation.tsmodels.tsCheckResiduals(m);
            n = numel(out.qqTheoretical);
            ref = -sqrt(2) * erfcinv(2 * ((1:n)' - 0.5) / n);
            tc.verifyEqual(out.qqTheoretical, ref, "AbsTol", 1e-8);
        end
    end
end

% ------------------------------------------------------------------------

function x = arSeries(seed, n)
% An AR(1) series, phi = 0.6, from its own stream (the global one untouched).
    x = filter(1, [1 -0.6], randn(RandStream("twister", "Seed", seed), n, 1));
end
