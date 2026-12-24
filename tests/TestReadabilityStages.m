classdef TestReadabilityStages < matlab.unittest.TestCase
%TESTREADABILITYSTAGES  Regression tests for the readability review of the stage functions (2.3.0).
%
%   DESCRIPTION
%     The readability review of release 2.2.1 renamed options and output
%     fields of align, checkAlignment, noise, fill, observability,
%     bootstrap, crossval, drivers, correlate, regressDrivers,
%     partialCorrelation and binnedMap, and listed four suspected logic
%     issues. Each renamed option keeps its old name as a deprecated alias
%     until 3.0.0: the old name must give the same result as the new one,
%     and both given with different values must refuse with aliasConflict.
%     Each renamed output field is returned under both names. Each suspect
%     is pinned by a test that states the documented behaviour.
%
%   COVERAGE
%     contract    - aliases: fill MaxGap -> MaxGapDuration and
%                   gaps.width -> gaps.window; noise MaxLag -> AcvMaxLag,
%                   Lags -> LjungBoxLags, nm.lags -> nm.lagSeconds;
%                   checkAlignment report.lags -> report.lagSeconds;
%                   observability Names -> RegressorNames; crossval Gap ->
%                   Buffer and info.gap -> info.buffer; correlate AcfLags
%                   -> AcfMaxLag and the name-value MaxLag next to the
%                   positional maxLag (maxLagMissing, aliasConflict);
%                   regressDrivers Names -> ParameterNames; binnedMap
%                   EdgesA/EdgesB next to the positional edges
%                   (edgesMissing, aliasConflict). fill: MaxGapDuration
%                   counts the missing samples (k*dt), the defaults of
%                   noise are unchanged, the refusal of Method "reference"
%                   cites no ticket.
%     reference   - observability: the kept weight fraction of an Arc is
%                   the fraction of kept rows and never above 1 (suspect
%                   observability.m:137, not a defect: Arc weights are 0
%                   or 1).
%     robustness  - correlate: an nEff below 3 gives a real NaN Fisher-z
%                   interval and the nEffInvalid warning (suspect
%                   correlate.m:219, not a defect: the guard now comes
%                   first); binnedMap ignores Inf values like NaN (suspect,
%                   help fixed); checkAlignment gives "undetermined" below
%                   2K+1 pairs at the peak and a verdict at 2K+1 (suspect,
%                   the documented criterion, pinned at its boundary).
%
%   ---------------------------------------------------------------------
%   timeSeriesPreparation v4.2.0 | 2026-12-05 14:00 (CET, UTC+01:00) | Matthias Weigelt with the help of Claude Code (Anthropic)

    methods (Test, TestTags = {'contract'})

        function fillMaxGapDurationAlias(tc)
            % The old name MaxGap gives the same arc and info as MaxGapDuration.
            arc = gappyArc();
            [newArc, newInfo] = timeSeriesPreparation.fill(arc, Method = "collocation", ...
                Model = ar1Model(0.7, 50), MaxGapDuration = 10);
            [oldArc, oldInfo] = timeSeriesPreparation.fill(arc, Method = "collocation", ...
                Model = ar1Model(0.7, 50), MaxGap = 10);
            tc.verifyEqual(oldArc.obs, newArc.obs);
            tc.verifyEqual(oldArc.filled, newArc.filled);
            tc.verifyEqual(oldInfo, newInfo);
            tc.verifyEqual(newInfo.maxGapDuration, 10);
            tc.verifyEqual(newInfo.maxGap, 10);
            % Both names with the same value are accepted.
            [~, bothInfo] = timeSeriesPreparation.fill(arc, Method = "collocation", ...
                Model = ar1Model(0.7, 50), MaxGapDuration = 10, MaxGap = 10);
            tc.verifyEqual(bothInfo, newInfo);
        end

        function fillMaxGapDurationAliasConflict(tc)
            arc = gappyArc();
            tc.verifyError(@() timeSeriesPreparation.fill(arc, Method = "collocation", ...
                Model = ar1Model(0.7, 50), MaxGapDuration = 10, MaxGap = 5), ...
                "timeSeriesPreparation:fill:aliasConflict");
        end

        function fillGapsWindowEqualsWidth(tc)
            % gaps.window is the W used; the deprecated gaps.width equals it.
            [~, info] = timeSeriesPreparation.fill(gappyArc(), Method = "collocation", ...
                Model = ar1Model(0.7, 50), MaxGapDuration = 10, Window = 7);
            tc.verifyEqual(info.gaps.window, 7);
            tc.verifyEqual(info.gaps.width, info.gaps.window);
            [~, none] = timeSeriesPreparation.fill(gappyArc());
            tc.verifyTrue(all(isnan(none.gaps.window)));
            tc.verifyEqual(none.gaps.width, none.gaps.window);
        end

        function fillMaxGapDurationCountsMissingSamples(tc)
            % MaxGapDuration is k*dt of the run of k missing samples: the
            % 5-sample gap at 1 s is filled at 5 s and too long at 4 s.
            arc = gappyArc();
            [~, at5] = timeSeriesPreparation.fill(arc, Method = "collocation", ...
                Model = ar1Model(0.7, 50), MaxGapDuration = 5);
            [~, at4] = timeSeriesPreparation.fill(arc, Method = "collocation", ...
                Model = ar1Model(0.7, 50), MaxGapDuration = 4);
            tc.verifyEqual(at5.gaps.status, "filled");
            tc.verifyEqual(at4.gaps.status, "tooLong");
        end

        function fillReferenceMessageHasNoTicket(tc)
            % The identifier is kept; the message no longer cites X-09.
            try
                timeSeriesPreparation.fill(gappyArc(), Method = "reference");
                tc.verifyFail("Method ""reference"" did not refuse.");
            catch err
                tc.verifyEqual(string(err.identifier), ...
                    "timeSeriesPreparation:fill:referenceDeferred");
                tc.verifyFalse(contains(string(err.message), "X-09"));
            end
        end

        function noiseAcvMaxLagAndLjungBoxLagsAliases(tc)
            % The old names give the same model, bit for bit (same seed).
            arc = gappyArc();
            newNm = timeSeriesPreparation.noise(arc, [1 0], AcvMaxLag = 10, LjungBoxLags = 5);
            oldNm = timeSeriesPreparation.noise(arc, [1 0], MaxLag = 10, Lags = 5);
            tc.verifyEqual(oldNm, newNm);
            tc.verifySize(newNm.acv, [11 1]);
        end

        function noiseAliasConflict(tc)
            arc = gappyArc();
            tc.verifyError(@() timeSeriesPreparation.noise(arc, [1 0], ...
                AcvMaxLag = 10, MaxLag = 11), ...
                "timeSeriesPreparation:noise:aliasConflict");
            tc.verifyError(@() timeSeriesPreparation.noise(arc, [1 0], ...
                LjungBoxLags = 5, Lags = 6), ...
                "timeSeriesPreparation:noise:aliasConflict");
        end

        function noiseLagSecondsEqualsLags(tc)
            % Defaults unchanged (AcvMaxLag 100); lagSeconds is in s and the
            % deprecated lags equals it.
            nm = timeSeriesPreparation.noise(gappyArc(), [1 0]);
            tc.verifySize(nm.acv, [101 1]);
            tc.verifyEqual(nm.lagSeconds, (0:100)');
            tc.verifyEqual(nm.lags, nm.lagSeconds);
        end

        function checkAlignmentLagSeconds(tc)
            t = int64(0:3599)' * int64(1e9);
            x = sin(double(t) * 1e-9 / 30) + cos(double(t) * 1e-9 / 7);
            rep = timeSeriesPreparation.checkAlignment(arcOf(t, x, "ACT1B"), ...
                arcOf(t, x, "MOD1B"), MaxLag = 10, Step = 2);
            tc.verifyEqual(rep.lagSeconds, (-10:2:10)');
            tc.verifyEqual(rep.lags, rep.lagSeconds);
            tc.verifyEqual(rep.verdict, "aligned");
        end

        function observabilityRegressorNamesAlias(tc)
            t = int64(0:999)' * int64(1e9);
            model = 1e-7 + 1e-9 * sin((0:999)' / 100);
            arc = arcOf(t, model, "ACT1B");
            X = [ones(1000, 1), model];
            newRep = timeSeriesPreparation.observability(arc, X, RegressorNames = ["bias" "scale"]);
            oldRep = timeSeriesPreparation.observability(arc, X, Names = ["bias" "scale"]);
            tc.verifyEqual(oldRep, newRep);
            tc.verifyEqual(newRep.names, ["bias" "scale"]);
            tc.verifyError(@() timeSeriesPreparation.observability(arc, X, ...
                RegressorNames = ["bias" "scale"], Names = ["b" "s"]), ...
                "timeSeriesPreparation:observability:aliasConflict");
        end

        function crossvalBufferAlias(tc)
            x = filter(1, [1 -0.5], randn(RandStream("twister", "Seed", 4), 1000, 1));
            mse = @(tr, te) mean((te - mean(tr, "omitnan")).^2, "omitnan");
            [newLoss, newInfo] = timeSeriesPreparation.crossval(x, mse, Folds = 5, Buffer = 7);
            [oldLoss, oldInfo] = timeSeriesPreparation.crossval(x, mse, Folds = 5, Gap = 7);
            tc.verifyEqual(oldLoss, newLoss);
            tc.verifyEqual(oldInfo, newInfo);
            tc.verifyEqual(newInfo.buffer, 7);
            tc.verifyEqual(newInfo.gap, newInfo.buffer);
            tc.verifyError(@() timeSeriesPreparation.crossval(x, mse, Buffer = 7, Gap = 8), ...
                "timeSeriesPreparation:crossval:aliasConflict");
        end

        function correlateMaxLagNameValue(tc)
            % The name-value MaxLag gives the positional maxLag's result;
            % both given with one value are accepted.
            [arc, drv] = laggedPair();
            white = struct("a", 1, "b", 1, "mu", 0);
            positional = timeSeriesPreparation.correlate(arc, drv, white, 10, BootLags = []);
            nameValue = timeSeriesPreparation.correlate(arc, drv, white, MaxLag = 10, ...
                BootLags = []);
            both = timeSeriesPreparation.correlate(arc, drv, white, 10, MaxLag = 10, BootLags = []);
            tc.verifyEqual(nameValue, positional);
            tc.verifyEqual(both, positional);
        end

        function correlateMaxLagMissingAndConflict(tc)
            [arc, drv] = laggedPair();
            white = struct("a", 1, "b", 1, "mu", 0);
            tc.verifyError(@() timeSeriesPreparation.correlate(arc, drv, white, BootLags = []), ...
                "timeSeriesPreparation:correlate:maxLagMissing");
            tc.verifyError(@() timeSeriesPreparation.correlate(arc, drv, white, 10, ...
                MaxLag = 9, BootLags = []), "timeSeriesPreparation:correlate:aliasConflict");
        end

        function correlateAcfMaxLagAlias(tc)
            [arc, drv] = laggedPair();
            white = struct("a", 1, "b", 1, "mu", 0);
            newRes = timeSeriesPreparation.correlate(arc, drv, white, 10, BootLags = [], ...
                AcfMaxLag = 5);
            oldRes = timeSeriesPreparation.correlate(arc, drv, white, 10, BootLags = [], ...
                AcfLags = 5);
            tc.verifyEqual(oldRes, newRes);
            tc.verifyError(@() timeSeriesPreparation.correlate(arc, drv, white, 10, ...
                BootLags = [], AcfMaxLag = 5, AcfLags = 4), ...
                "timeSeriesPreparation:correlate:aliasConflict");
        end

        function regressDriversParameterNamesAlias(tc)
            rs = RandStream("twister", "Seed", 21);
            Z = [randn(rs, 300, 1), rand(rs, 300, 1)];
            P = 2 + Z * [0.3; -0.5] + 0.1 * randn(rs, 300, 1);
            newRes = timeSeriesPreparation.regressDrivers(P, Z, ParameterNames = "bias", ...
                NBoot = 50);
            oldRes = timeSeriesPreparation.regressDrivers(P, Z, Names = "bias", NBoot = 50);
            tc.verifyEqual(oldRes, newRes);
            tc.verifyEqual(newRes.names, "bias");
            tc.verifyError(@() timeSeriesPreparation.regressDrivers(P, Z, ...
                ParameterNames = "bias", Names = "scale", NBoot = 50), ...
                "timeSeriesPreparation:regressDrivers:aliasConflict");
        end

        function binnedMapEdgesNameValue(tc)
            rs = RandStream("twister", "Seed", 23);
            beta = 180 * rand(rs, 500, 1) - 90;
            u = 360 * rand(rs, 500, 1);
            r = sind(u) .* cosd(beta) + 0.1 * randn(rs, 500, 1);
            positional = timeSeriesPreparation.binnedMap(r, beta, u, -90:30:90, 0:90:360);
            nameValue = timeSeriesPreparation.binnedMap(r, beta, u, EdgesA = -90:30:90, ...
                EdgesB = 0:90:360);
            mixed = timeSeriesPreparation.binnedMap(r, beta, u, -90:30:90, EdgesB = 0:90:360);
            tc.verifyEqual(nameValue, positional);
            tc.verifyEqual(mixed, positional);
        end

        function binnedMapEdgesMissingAndConflict(tc)
            v = (1:4)';
            tc.verifyError(@() timeSeriesPreparation.binnedMap(v, v, v), ...
                "timeSeriesPreparation:binnedMap:edgesMissing");
            tc.verifyError(@() timeSeriesPreparation.binnedMap(v, v, v, EdgesA = [0 5]), ...
                "timeSeriesPreparation:binnedMap:edgesMissing");
            tc.verifyError(@() timeSeriesPreparation.binnedMap(v, v, v, [0 5], [0 5], ...
                EdgesA = [0 4]), "timeSeriesPreparation:binnedMap:aliasConflict");
        end
    end

    methods (Test, TestTags = {'reference'})

        function observabilityWeightFractionIsKeptRowFraction(tc)
            % Suspect observability.m:137 (sum(W)/N assumes weights <= 1):
            % an Arc's weights are the minimum over its layers, 0 or 1, so
            % the fraction is the kept-row fraction. Hand oracle: 300 of
            % 1000 rows removed -> 0.7.
            t = int64(0:999)' * int64(1e9);
            model = 1e-7 + 1e-9 * sin((0:999)' / 100);
            remove = false(1000, 1);
            remove(101:400) = true;
            arc = addLayer(arcOf(t, model, "ACT1B"), "test", remove);
            tc.verifyTrue(all(arc.weights == 0 | arc.weights == 1));
            rep = timeSeriesPreparation.observability(arc, [ones(1000, 1), model], ...
                MinWeightFraction = 0.5);
            tc.verifyEqual(rep.weightFraction, 0.7, "AbsTol", 1e-15);
            tc.verifyEqual(rep.nRows, 700);
            tc.verifyLessThanOrEqual(rep.weightFraction, 1);
        end
    end

    methods (Test, TestTags = {'robustness'})

        function correlateNEffInvalidGivesRealNaNInterval(tc)
            % Suspect correlate.m:219-220 (a complex half-width computed
            % before the NaN guard). An alternating residual (rho(1) near
            % -1) against a ramp driver (rho(1) near +1) with AcfMaxLag 1
            % gives a Bartlett sum near -1, nEff = n/(1 - 1.96) < 0 (NumPy:
            % -416 for n = 400): the warning fires and every Fisher-z bound
            % is a real NaN.
            [arc, drv] = alternatingPair();
            white = struct("a", 1, "b", 1, "mu", 0);
            call = @() timeSeriesPreparation.correlate(arc, drv, white, MaxLag = 2, ...
                AcfMaxLag = 1, BootLags = []);
            tc.verifyWarning(call, "timeSeriesPreparation:correlate:nEffInvalid");
            tc.applyFixture(matlab.unittest.fixtures.SuppressedWarningsFixture( ...
                "timeSeriesPreparation:correlate:nEffInvalid"));
            res = call();
            tc.verifyLessThan(res.nEff, 3);
            tc.verifyTrue(isreal(res.ci));
            tc.verifyTrue(all(isnan(res.ci), "all"));
            tc.verifyTrue(all(isfinite(res.r)));
        end

        function binnedMapIgnoresInfValues(tc)
            % Suspect binnedMap.m:82: Inf in value is ignored like NaN, and
            % Inf in a coordinate falls outside the edges; the result equals
            % the one without those samples.
            v = [1; 2; 3; 4; 5; Inf; -Inf; 6];
            a = [0.5; 0.5; 1.5; 1.5; 0.5; 0.5; 1.5; Inf];
            b = [0.5; 0.5; 0.5; 0.5; 1.5; 0.5; 0.5; 0.5];
            got = timeSeriesPreparation.binnedMap(v, a, b, [0 1 2], [0 1 2]);
            keep = 1:5;
            want = timeSeriesPreparation.binnedMap(v(keep), a(keep), b(keep), [0 1 2], [0 1 2]);
            tc.verifyEqual(got, want);
            tc.verifyEqual(got.nUsed, 5);
            tc.verifyEqual(got.count, [2 1; 2 0]);
        end

        function checkAlignmentUndeterminedBelowTwoKPlusOnePairs(tc)
            % Suspect checkAlignment.m:200 ("undetermined" below 2K+1 pairs
            % at the peak lag): the documented criterion, pinned at its
            % boundary. MaxLag 60 at Step 1 searches 121 lags; identical
            % series of 121 samples peak at lag 0 with 121 pairs and are
            % aligned, 120 samples are undetermined.
            ok = identicalPair(121);
            tc.verifyEqual(ok.verdict, "aligned");
            tc.verifyEqual(ok.lag, 0, "AbsTol", 1e-9);
            tc.verifyEqual(max(ok.pairs), 121);
            tc.verifyWarning(@() identicalPair(120), ...
                "timeSeriesPreparation:checkAlignment:undetermined");
            tc.applyFixture(matlab.unittest.fixtures.SuppressedWarningsFixture( ...
                "timeSeriesPreparation:checkAlignment:undetermined"));
            short = identicalPair(120);
            tc.verifyEqual(short.verdict, "undetermined");
            tc.verifyTrue(isnan(short.lag));
            tc.verifyEqual(max(short.pairs), 120);
        end
    end
end

% ------------------------------------------------------------------------

function arc = arcOf(t, x, product)
% A one-column arc of PRODUCT on the int64 GPS-ns epochs t.
    aux = struct("obsNames", {{'lin_accl_x'}}, "variableNames", {{'lin_accl_x'}}, ...
        "variableFieldNames", {{'lin_accl_x'}}, ...
        "variableUnits", struct("lin_accl_x", "m/s2"), ...
        "fileName", product + "_2020-01-01_C_04.txt", "product", product);
    arc = timeSeriesPreparation.Arc(t, x, aux);
end

function arc = gappyArc()
% The help example of fill: an AR(1) at 1 Hz with a 5-sample gap at 700:704.
    x = filter(1, [1 -0.7], randn(RandStream("twister", "Seed", 5), 1500, 1));
    x(700:704) = NaN;
    arc = arcOf(int64(0:1499)' * int64(1e9), x, "ACT1B");
end

function model = ar1Model(phi, L)
% The exact AR(1) covariance model (unit innovation variance) at 1 s, lags 0..L.
    model = struct("acv", phi .^ (0:L)' / (1 - phi^2), "dt", 1, "mu", 0);
end

function [arc, drv] = laggedPair()
% The help example of correlate: a driver acting 5 s late on a white residual.
    rs = RandStream("twister", "Seed", 9);
    d = randn(rs, 2005, 1);
    t = int64(0:1999)' * int64(1e9);
    arc = arcOf(t, randn(rs, 2000, 1) + 0.5 * d(1:2000), "ACT1B");
    drv = timeSeriesPreparation.drivers(arc, struct("name", "d", "t", t, ...
        "value", d(6:2005), "unit", "1"));
end

function [arc, drv] = alternatingPair()
% An alternating residual and a ramp driver, 400 samples at 1 s.
    n = 400;
    t = int64(0:n-1)' * int64(1e9);
    x = (-1) .^ (0:n-1)' + 0.1 * randn(RandStream("twister", "Seed", 31), n, 1);
    arc = arcOf(t, x, "ACT1B");
    drv = timeSeriesPreparation.drivers(arc, struct("name", "ramp", "t", t, ...
        "value", (1:n)', "unit", "1"));
end

function rep = identicalPair(n)
% checkAlignment of two identical n-sample series at 1 s, MaxLag 60.
    t = int64(0:n-1)' * int64(1e9);
    x = sin(double(t) * 1e-9 / 30) + cos(double(t) * 1e-9 / 7);
    rep = timeSeriesPreparation.checkAlignment(arcOf(t, x, "ACT1B"), arcOf(t, x, "MOD1B"));
end
