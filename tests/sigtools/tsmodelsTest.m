classdef tsmodelsTest < matlab.unittest.TestCase
%TSMODELSTEST  tsmodels group: ACF/PACF, differencing, ARIMA fit, order selection, forecast, gaps.
%
%   DESCRIPTION
%     Class-based unit and integration tests of the tsmodels group: tsAcf,
%     tsPacf, tsDiff/tsIntegrate, tsFitArima (exact, css, yw), the
%     tsFitAR/MA/ARMA wrappers, tsAutoArima, tsForecast, tsLjungBox,
%     tsModelDisp and the missing-data (NaN on a regular grid) code paths.
%
%     This is the sigtools v1.3.1 suite, carried over at X-02 with its
%     assertions unchanged; only the help block and the grouping of the test
%     methods by tag are new.
%
%   COVERAGE
%     reference    - ACF of white noise and MA(1), PACF of AR(1); AR, MA and
%                    ARMA recovery by yw and exact ML; exact logL equals the
%                    AR(1) closed form and, with gaps, the marginal Gaussian
%                    likelihood; order selection; mean reversion and one-
%                    step SE of forecasts; Ljung-Box null; SE coverage.
%     contract     - positive SEs; aic and bic by their definitions;
%                    wrappers equal the core fit; ARIMA forecast shape and
%                    widening; tsModelDisp prints the model.
%     metamorphic  - tsIntegrate inverts tsDiff for d = 0..3.
%     robustness   - Inf, too-large difference orders and too-short series
%                    are refused; gaps: pairwise ACF, recovery, NaN
%                    residuals, forecasts, block gaps, refusal of css/yw and
%                    of differencing; near-unit-root fits stay stationary
%                    and finite; the PD-projected PACF stays in [-1,1].
%
%   ---------------------------------------------------------------------
%   timeSeriesPreparation v3.0.2 | 2026-09-23 12:00 (CEST, UTC+02:00) | Matthias Weigelt with the help of Claude Code (Anthropic)

    methods (Test, TestTags = {'reference'})

    % ---------------------------------------------------------------- ACF
    function acfWhiteNoise(tc)
        rng(101);
        x = randn(5000,1);
        [rho,~,conf] = timeSeriesPreparation.tsmodels.tsAcf(x, 20);
        tc.verifyEqual(rho(1), 1, 'AbsTol', 1e-12);
        tc.verifyGreaterThan(mean(abs(rho(2:end)) < 3*conf), 0.9);
    end

    function acfMA1Known(tc)
        rng(102);
        th = 0.5; x = local_simMA(th, 20000);
        rho = timeSeriesPreparation.tsmodels.tsAcf(x, 2);
        tc.verifyEqual(rho(2), th/(1+th^2), 'AbsTol', 0.03);
        tc.verifyEqual(rho(3), 0, 'AbsTol', 0.03);
    end

    % --------------------------------------------------------------- PACF
    function pacfAR1(tc)
        rng(103);
        phi = 0.7; x = local_simAR(phi, 20000);
        pac = timeSeriesPreparation.tsmodels.tsPacf(x, 5);
        tc.verifyEqual(pac(1), phi, 'AbsTol', 0.03);
        tc.verifyTrue(all(abs(pac(2:end)) < 0.05));
    end

    % ------------------------------------------------------ estimation
    function ywAR2Recovery(tc)
        rng(105);
        phi = [0.5; -0.3]; x = local_simAR(phi, 5000);
        m = timeSeriesPreparation.tsmodels.tsFitArima(x, 2, 0, 0, 'Method', 'yw');
        tc.verifyEqual(m.ar(:), phi, 'AbsTol', 0.05);
        tc.verifyGreaterThan(m.sigma2, 0);
    end

    function exactAR1Recovery(tc)
        rng(106);
        phi = 0.7; x = local_simAR(phi, 3000);
        m = timeSeriesPreparation.tsmodels.tsFitArima(x, 1, 0, 0, 'Method', 'exact');
        tc.verifyEqual(m.ar(1), phi, 'AbsTol', 0.05);
        tc.verifyEqual(m.mu, 0, 'AbsTol', 0.1);
    end

    function exactMA1Recovery(tc)
        rng(107);
        th = 0.6; x = local_simMA(th, 3000);
        m = timeSeriesPreparation.tsmodels.tsFitArima(x, 0, 0, 1, 'Method', 'exact');
        tc.verifyEqual(m.ma(1), th, 'AbsTol', 0.06);
    end

    function exactARMA21Recovery(tc)
        rng(108);
        phi = [0.5; -0.3]; th = 0.4;
        x = local_simARMA(phi, th, 4000);
        m = timeSeriesPreparation.tsmodels.tsFitArima(x, 2, 0, 1, 'Method', 'exact');
        tc.verifyEqual(m.ar(:), phi, 'AbsTol', 0.08);
        tc.verifyEqual(m.ma(1), th, 'AbsTol', 0.10);
    end

    function exactVsCssClose(tc)
        rng(109);
        phi = 0.6; x = local_simAR(phi, 3000);
        me = timeSeriesPreparation.tsmodels.tsFitArima(x, 1, 0, 0, 'Method', 'exact');
        mc = timeSeriesPreparation.tsmodels.tsFitArima(x, 1, 0, 0, 'Method', 'css');
        tc.verifyEqual(me.ar(1), mc.ar(1), 'AbsTol', 0.02);
    end

    function exactLLMatchesClosedFormAR1(tc)
        rng(110);
        phi = 0.5; x = local_simAR(phi, 500); x = x - mean(x);
        m = timeSeriesPreparation.tsmodels.tsFitArima(x, 1, 0, 0, 'Method', 'exact', 'Constant', false);
        ph = m.ar(1); s2 = m.sigma2; n = numel(x);
        v0 = s2/(1 - ph^2);
        ll = -0.5*(log(2*pi*v0) + x(1)^2/v0);
        for t = 2:n
            ll = ll - 0.5*(log(2*pi*s2) + (x(t)-ph*x(t-1))^2/s2);
        end
        tc.verifyEqual(m.logL, ll, 'AbsTol', 1e-6);
    end

    % ------------------------------------------------------- forecasting
    function forecastAR1MeanRevert(tc)
        rng(115);
        phi = 0.6; x = local_simAR(phi, 2000) + 5;
        m = timeSeriesPreparation.tsmodels.tsFitArima(x, 1, 0, 0);
        yh = timeSeriesPreparation.tsmodels.tsForecast(m, 30);
        tc.verifyEqual(yh(end), m.mu, 'AbsTol', 0.3);
        tc.verifyGreaterThan(abs(yh(1)-m.mu), abs(yh(end)-m.mu));
    end

    function forecastOneStepSE(tc)
        rng(116);
        phi = 0.5; x = local_simAR(phi, 2000);
        m = timeSeriesPreparation.tsmodels.tsFitArima(x, 1, 0, 0);
        [~, se] = timeSeriesPreparation.tsmodels.tsForecast(m, 5, 0.05);
        tc.verifyEqual(se(1), sqrt(m.sigma2), 'AbsTol', 1e-6);
        tc.verifyTrue(all(diff(se) >= -1e-9));
    end

    % ------------------------------------------------------- diagnostics
    function ljungBoxNull(tc)
        rng(118);
        x = randn(3000,1);
        [~, pv] = timeSeriesPreparation.tsmodels.tsLjungBox(x, 20, 0);
        tc.verifyGreaterThan(pv, 0.01);
    end

    function missLLMatchesMarginalAR1(tc)
        rng(122);
        phi = 0.6; x = local_simAR(phi, 400); x = x - mean(x);
        xg = x; xg(rand(numel(x),1) < 0.35) = NaN; xg(50:70) = NaN;
        m  = timeSeriesPreparation.tsmodels.tsFitArima(xg, 1, 0, 0, 'Constant', false);
        ph = m.ar(1); s2 = m.sigma2;
        idx = find(~isnan(xg)); xo = xg(idx); mm = numel(idx);
        v   = s2/(1 - ph^2);
        D   = abs(idx - idx');
        Sig = v * ph.^D;
        L   = chol(Sig, 'lower');
        sol = L \ xo;
        ll  = -0.5*(mm*log(2*pi) + 2*sum(log(diag(L))) + sol'*sol);
        tc.verifyEqual(m.logL, ll, 'AbsTol', 1e-4);
    end

    function seCoversTruth(tc)
        % The true parameter should lie within ~3 standard errors of the
        % estimate on average - a direct check that stdErr is well scaled.
        phi = 0.6; nHit = 0; N = 12;
        for r = 1:N
            rng(400 + r);
            x = local_simAR(phi, 1500);
            m = timeSeriesPreparation.tsmodels.tsFitArima(x, 1, 0, 0);
            se = m.stdErr(end);                    % SE of the AR coefficient
            if isfinite(se) && abs(m.ar(1) - phi) <= 3*se
                nHit = nHit + 1;
            end
        end
        tc.verifyGreaterThanOrEqual(nHit, N - 2);  % almost always covered
    end

    end

    methods (Test, TestTags = {'contract'})

    function stdErrPositive(tc)
        rng(111);
        x = local_simAR(0.6, 2000);
        m = timeSeriesPreparation.tsmodels.tsFitArima(x, 1, 0, 0);
        tc.verifyNotEmpty(m.stdErr);
        se = m.stdErr(~isnan(m.stdErr));
        tc.verifyTrue(all(se > 0));
    end

    function aicBicConsistency(tc)
        rng(112);
        x = local_simAR(0.6, 1000);
        m = timeSeriesPreparation.tsmodels.tsFitArima(x, 1, 0, 0);
        tc.verifyEqual(m.aic, -2*m.logL + 2*m.k, 'AbsTol', 1e-9);
        tc.verifyEqual(m.bic, -2*m.logL + m.k*log(m.nObs), 'AbsTol', 1e-9);
    end

    % --------------------------------------------------------- wrappers

    function arimaForecastRuns(tc)
        rng(117);
        z = cumsum(0.05 + randn(400,1));
        m = timeSeriesPreparation.tsmodels.tsFitArima(z, 1, 1, 1);
        [yh, se, lo, hi] = timeSeriesPreparation.tsmodels.tsForecast(m, 15);
        tc.verifyTrue(numel(yh) == 15 && all(isfinite(yh)));
        tc.verifyTrue(all(hi >= lo));
        tc.verifyTrue(all(diff(se) > 0));
    end

    function modelDispRuns(tc)
        rng(119);
        x = local_simARMA([0.5;-0.2], 0.3, 1500);
        m = timeSeriesPreparation.tsmodels.tsFitArima(x, 2, 0, 1);
        % capture output to keep the test quiet and assert it does not error
        s = evalc('timeSeriesPreparation.tsmodels.tsModelDisp(m)');
        tc.verifyTrue(contains(s, 'ARMA'));
        tc.verifyTrue(contains(s, 'AIC'));
    end

    end

    methods (Test, TestTags = {'metamorphic'})

    % ------------------------------------------------- diff / integrate
    function diffIntegrateRoundtrip(tc)
        rng(104);
        x = cumsum(cumsum(randn(80,1))) + (1:80)'.^1.5;
        for d = 0:3
            [y, x0] = timeSeriesPreparation.tsmodels.tsDiff(x, d);
            xr = timeSeriesPreparation.tsmodels.tsIntegrate(y, x0);
            tc.verifyEqual(xr, x, 'AbsTol', 1e-8);
        end
    end

    end

    methods (Test, TestTags = {'robustness'})

    function acfRejectsInf(tc)
        tc.verifyError(@() timeSeriesPreparation.tsmodels.tsAcf([1 2 Inf 4]), 'timeSeriesPreparation:tsAcf:badData');
    end

    function diffRejectsTooLargeOrder(tc)
        tc.verifyError(@() timeSeriesPreparation.tsmodels.tsDiff(1:5, 10), 'timeSeriesPreparation:tsDiff:tooShort');
    end

    % -------------------------------------------------------- validation
    function shortSeriesErrors(tc)
        tc.verifyError(@() timeSeriesPreparation.tsmodels.tsFitArima((1:6)', 3, 0, 3), 'timeSeriesPreparation:tsFitArima:tooShort');
    end

    % ------------------------------------------------------- missing data
    function acfPairwiseGaps(tc)
        rng(120);
        phi = 0.7; x = local_simAR(phi, 8000);
        xg = local_gapify(x, 0.3);
        [rho, ~, ~, nP] = timeSeriesPreparation.tsmodels.tsAcf(xg, 4);
        tc.verifyEqual(rho(1), 1, 'AbsTol', 1e-12);
        tc.verifyEqual(rho(2), phi,   'AbsTol', 0.04);
        tc.verifyEqual(rho(3), phi^2, 'AbsTol', 0.05);
        tc.verifyTrue(nP(2) > 0 && nP(2) < numel(x));
    end

    function missAR1Recovery(tc)
        rng(121);
        phi = 0.7; x = local_simAR(phi, 3000);
        xg = local_gapify(x, 0.3);
        m  = timeSeriesPreparation.tsmodels.tsFitArima(xg, 1, 0, 0);
        tc.verifyEqual(m.ar(1), phi, 'AbsTol', 0.06);
        tc.verifyLessThan(m.nObs, m.n);
        tc.verifyEqual(m.nObs, sum(~isnan(xg)));
    end

    function missResidNaNAtGaps(tc)
        rng(123);
        x  = local_simAR(0.6, 1000);
        xg = local_gapify(x, 0.2);
        m  = timeSeriesPreparation.tsmodels.tsFitArima(xg, 1, 0, 0);
        tc.verifyTrue(all(isnan(m.resid(~m.obs))));
        tc.verifyTrue(all(isfinite(m.resid(m.obs))));
    end

    function missForecastRuns(tc)
        rng(124);
        x  = local_simAR(0.6, 1500) + 3;
        xg = local_gapify(x, 0.25);
        m  = timeSeriesPreparation.tsmodels.tsFitArima(xg, 1, 0, 0);
        [yh, se, lo, hi] = timeSeriesPreparation.tsmodels.tsForecast(m, 20);
        tc.verifyTrue(numel(yh) == 20 && all(isfinite(yh)));
        tc.verifyTrue(all(hi >= lo));
        tc.verifyTrue(all(diff(se) >= -1e-9));
        tc.verifyEqual(yh(end), m.mu, 'AbsTol', 0.4);
    end

    function missBlockGapRecovery(tc)
        rng(125);
        phi = 0.7; x = local_simAR(phi, 3000);
        xg = x; xg(1200:1500) = NaN;
        m  = timeSeriesPreparation.tsmodels.tsFitArima(xg, 1, 0, 0);
        tc.verifyEqual(m.ar(1), phi, 'AbsTol', 0.06);
    end

    function missARMARecovery(tc)
        % The class-based twin of the legacy case test_miss_arma_recovery
        % (D-27, 2.3.3): same model, length, gap fraction and tolerances, so
        % the fast tier runs the gapped ARMA fit that TestSigtoolsLegacy
        % runs only in the speed tier.
        rng(128);
        phi = [0.5; -0.3]; th = 0.4;
        x  = local_simARMA(phi, th, 5000);
        xg = local_gapify(x, 0.25);
        m  = timeSeriesPreparation.tsmodels.tsFitArima(xg, 2, 0, 1);
        tc.verifyEqual(m.ar(:), phi, 'AbsTol', 0.10);
        tc.verifyEqual(m.ma(1), th,  'AbsTol', 0.12);
    end

    function missRequiresExact(tc)
        rng(126);
        xg = local_gapify(local_simAR(0.6, 500), 0.2);
        tc.verifyError(@() timeSeriesPreparation.tsmodels.tsFitArima(xg, 1, 0, 0, 'Method', 'css'), ...
            'timeSeriesPreparation:tsFitArima:gapsNeedExact');
        tc.verifyError(@() timeSeriesPreparation.tsmodels.tsFitArima(xg, 1, 0, 0, 'Method', 'yw'), ...
            'timeSeriesPreparation:tsFitArima:gapsNeedExact');
    end

    function missNoDiff(tc)
        rng(127);
        xg = local_gapify(local_simAR(0.6, 500), 0.2);
        tc.verifyError(@() timeSeriesPreparation.tsmodels.tsFitArima(xg, 1, 1, 0), 'timeSeriesPreparation:tsFitArima:gapsWithDiff');
    end

    % ------------------------------------- reparametrisation robustness

    function dlyapStableNearUnitRoot(tc)
        % The doubling Lyapunov solver must still give a finite likelihood for
        % a persistent AR(1) close to the unit circle.
        rng(500);
        x = local_simAR(0.95, 2000);
        m = timeSeriesPreparation.tsmodels.tsFitArima(x, 1, 0, 0);
        tc.verifyTrue(isfinite(m.logL));
        tc.verifyGreaterThan(m.sigma2, 0);
        tc.verifyLessThan(abs(m.ar(1)), 1);
    end

    % ------------------------------------------ nearest-PD PACF option
    function pacfMakePSDBounded(tc)
        rng(600);
        phi = 0.8; x = local_simAR(phi, 6000);
        xg = local_gapify(x, 0.45);                % heavy gapping
        pac = timeSeriesPreparation.tsmodels.tsPacf(xg, 15, true);                % request PD projection
        tc.verifyTrue(all(abs(pac) <= 1 + 1e-8), '|PACF|<=1 after PD projection');
        tc.verifyEqual(pac(1), phi, 'AbsTol', 0.08);
    end

    end

    methods (Test, TestTags = {'reference', 'extended'})
    % 'extended': a slow statistical recovery study (> 60 s on A8, 2026-11-14),
    % run by the extended suite, not on every pull request.

    % -------------------------------------------------- order selection
    function autoSelectsTrueOrder(tc)
        % Representative: TestNumericsReview/n008CssSelectionScaleInvariant
        %   (the same tsAutoArima selection; the true-order bound is checked only here).
        rng(114);
        phi = [0.6; -0.25]; x = local_simAR(phi, 3000);
        best = timeSeriesPreparation.tsmodels.tsAutoArima(x, 3, 2, 0, 'Criterion', 'bic');
        tc.verifyGreaterThanOrEqual(best.p, 2);
        tc.verifyLessThanOrEqual(best.q, 1);
    end

    function higherOrderRecovery(tc)
        % Representative: tsmodelsExtraTest/multiStartBeatsSingle,
        %   tsmodelsTest/exactARMA21Recovery (the same multi-start fit; the multi-seed
        %   bias bound is checked only here).
        % ARMA(3,2): the reparametrised multi-start optimiser should recover
        % the mean coefficients across several seeds (the old single-start
        % fminsearch was unreliable here).
        truePhi = [0.3; 0.2; -0.15]; trueTh = [0.4; -0.2];
        arEst = zeros(3, 6); maEst = zeros(2, 6);
        for r = 1:6
            rng(300 + r);
            x = local_simARMA(truePhi, trueTh, 3000);
            m = timeSeriesPreparation.tsmodels.tsFitArima(x, 3, 0, 2);
            arEst(:, r) = m.ar(:); maEst(:, r) = m.ma(:);
        end
        tc.verifyEqual(mean(arEst, 2), truePhi, 'AbsTol', 0.12);
        tc.verifyEqual(mean(maEst, 2), trueTh,  'AbsTol', 0.15);
    end
    end

    methods (Test, TestTags = {'robustness'})
        % Back in the fast tier at 2.3.3 (D-27): 1-4 s on matthiaspc, not
        % the > 10 s of CI run 46191856275 that moved it out at 2.0.0.
    function fitAlwaysStationary(tc)
        % Reparametrised fit must return a stationary AR and invertible MA
        % for every realisation, even near-unit-root data.
        rng(200);
        for trial = 1:8
            x = local_simARMA([0.7; 0.2], 0.5, 1500);   % close to non-stationary
            m = timeSeriesPreparation.tsmodels.tsFitArima(x, 2, 0, 1);
            arRoots = abs(roots([1; -m.ar(:)]));
            maRoots = abs(roots([1; m.ma(:)]));
            tc.verifyLessThan(max(arRoots), 1 + 1e-6, 'AR must be stationary');
            tc.verifyLessThan(max(maRoots), 1 + 1e-6, 'MA must be invertible');
        end
    end
    end

    methods (Test, TestTags = {'contract'})
        % Back in the fast tier at 2.3.3 (D-27): 1-4 s on matthiaspc, not
        % the > 10 s of CI run 46191856275 that moved it out at 2.0.0.
    function wrappersMatchCore(tc)
        rng(113);
        x = local_simARMA([0.5;-0.2], 0.3, 2000);
        tc.verifyEqual(timeSeriesPreparation.tsmodels.tsFitAR(x,2).ar,   timeSeriesPreparation.tsmodels.tsFitArima(x,2,0,0).ar,   'AbsTol', 1e-10);
        tc.verifyEqual(timeSeriesPreparation.tsmodels.tsFitMA(x,1).ma,   timeSeriesPreparation.tsmodels.tsFitArima(x,0,0,1).ma,   'AbsTol', 1e-10);
        tc.verifyEqual(timeSeriesPreparation.tsmodels.tsFitARMA(x,2,1).ar, timeSeriesPreparation.tsmodels.tsFitArima(x,2,0,1).ar, 'AbsTol', 1e-10);
    end
    end
end

% ====================================================================
% Local simulation helpers (base MATLAB)
% ====================================================================
function x = local_simAR(phi, n, burn)
    if nargin < 3, burn = 200; end
    phi = phi(:); p = numel(phi); N = n + burn;
    e = randn(N,1); x = zeros(N,1);
    for t = p+1:N
        x(t) = phi.' * x(t-1:-1:t-p) + e(t);
    end
    x = x(burn+1:end);
end

function x = local_simMA(theta, n, burn)
    if nargin < 3, burn = 200; end
    theta = theta(:); q = numel(theta); N = n + burn;
    e = randn(N+q,1); x = zeros(N,1);
    for t = 1:N
        x(t) = e(t+q) + theta.' * e(t+q-1:-1:t);
    end
    x = x(burn+1:end);
end

function x = local_simARMA(phi, theta, n, burn)
    if nargin < 4, burn = 300; end
    phi = phi(:); theta = theta(:);
    p = numel(phi); q = numel(theta); N = n + burn;
    e = randn(N,1); x = zeros(N,1);
    for t = max(p,q)+1:N
        ar = 0; if p>0, ar = phi.'  * x(t-1:-1:t-p); end
        ma = 0; if q>0, ma = theta.'* e(t-1:-1:t-q); end
        x(t) = ar + e(t) + ma;
    end
    x = x(burn+1:end);
end

function xg = local_gapify(x, frac)
    xg = x; xg(rand(numel(x),1) < frac) = NaN;
end
