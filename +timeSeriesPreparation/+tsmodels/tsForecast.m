function [yhat, se, lo, hi] = tsForecast(model, h, varargin)
%TSFORECAST  h-step forecasts and prediction intervals of an (S)ARIMA model.
%
%   SYNTAX
%     [yhat, se, lo, hi] = timeSeriesPreparation.tsmodels.tsForecast(model, h)
%     [yhat, se, lo, hi] = timeSeriesPreparation.tsmodels.tsForecast(model, h, alpha)
%     [yhat, se, lo, hi] = timeSeriesPreparation.tsmodels.tsForecast(model, h, 0.05, Bootstrap = true, NBoot = 5000, Seed = 1)
%
%   DESCRIPTION
%     Point forecasts on the original scale, their standard errors and
%     (1 - alpha) prediction intervals, for a model from tsFitArima (and
%     its wrappers tsFitAR, tsFitMA, tsFitARMA, tsAutoArima) or from
%     tsFitSarima. Three paths, chosen from the model's fields:
%       ARIMA     The ARMA recursion runs on the differenced series xd
%                 with future innovations set to zero; an exact-ML model
%                 (the default of tsFitArima) is instead forecast from the
%                 Kalman state of the filter run through xd, the exact
%                 conditional mean (2.2.0, S-004). The forecast error
%                 variance is sigma^2 cumsum(psi.^2) with the MA(inf)
%                 psi-weights; for d > 0 the path is integrated d times
%                 from the last observed values and psi is summed d times,
%                 so the one-step variance is sigma^2 exactly.
%       SARIMA    (fields arExpanded, maExpanded, diffInfo) The same on
%                 the expanded ARMA, also from the Kalman state for an
%                 exact-ML model; the path is re-integrated through
%                 Delta(B) = (1-B)^d (1-B^s)^D from the observed tail, and
%                 the variance uses Psi(B) = psi(B) / Delta(B).
%       gaps      (field obs not all true; d = D = 0) The missing-data
%                 Kalman filter of the fit runs to the end of the record,
%                 from the stationary covariance of
%                 timeSeriesPreparation.internal.dlyap (tolerance 1e-14,
%                 60 doublings), and the state is projected forward;
%                 se = sqrt(sigma^2 P(1,1)).
%     The Gaussian interval is yhat -/+ z se with z the standard normal
%     quantile at 1 - alpha/2 (Acklam's rational approximation). With
%     Bootstrap the interval is instead the empirical alpha/2 and
%     1 - alpha/2 quantile of yhat + err_k, err_k = sum_j Psi_(j+1) e*_(k-j),
%     over NBoot draws e* with replacement from the centred finite model
%     residuals, without the leading residuals a CSS or Yule-Walker fit
%     fixes at zero; it captures skewed or heavy-tailed innovations. se
%     stays the Gaussian psi-weight standard error. Base MATLAB only.
%
%   INPUTS
%     model  (1,1) struct   -   From tsFitArima, tsFitAR, tsFitMA,
%                               tsFitARMA, tsAutoArima or tsFitSarima.
%     h      (1,1) double   -   Forecast horizon in samples, a positive
%                               integer.
%     alpha  (1,1) double   -   Significance of the interval, in (0, 1),
%                               coverage 1 - alpha; [] or omitted: 0.05.
%
%   OPTIONS
%     Bootstrap  (1,1) logical  [false]  Residual-bootstrap interval
%                                        instead of the Gaussian one; not
%                                        for gap-fitted models.
%     NBoot      (1,1) double   [2000]   Bootstrap replications, >= 100;
%                                        rounded.
%     Seed       (1,1) double   [[]]     rng seed for the bootstrap (any
%                                        value rng accepts); the global
%                                        state is restored after. [] draws
%                                        from the global stream.
%
%   OUTPUTS
%     yhat  (h,1) double   -   Point forecasts, original scale.
%     se    (h,1) double   -   Forecast standard errors, non-decreasing in
%                              the horizon.
%     lo    (h,1) double   -   Lower bound of the (1 - alpha) interval.
%     hi    (h,1) double   -   Upper bound of the (1 - alpha) interval.
%
%   ACCURACY
%     sigtools v1.3.1 but for 2.2.0's fixes: an exact-ML model is
%     forecast from its Kalman state (the exact conditional mean; v1.3.1
%     fed its scaled standardised innovations into the MA recursion, off
%     by 0.15 % at theta = 0.99 and n = 100), and the bootstrap pool of a
%     CSS model leaves out the residuals CSS fixes at zero.
%     TestSigtoolsEquivalence (to 3.0.1) listed these as departures. The sigtools
%     HANDOFF (section 3) records: the seasonal path
%     against a 150k-200k-run Monte Carlo for SARIMA(1,0,0)(1,1,0)_4 and
%     (1,1,1)(1,1,0)_4 gives the point forecast to Monte-Carlo noise, se
%     within about 0.3 % and the one-step se exactly; the bootstrap
%     half-width reproduces the Gaussian one to about 1-3 % for Gaussian
%     residuals, with about nominal out-of-sample coverage for Gaussian
%     and skewed innovations. The normal quantile is good to about 1e-9
%     (the source's comment on its Acklam approximation).
%
%   ERRORS
%     Model:
%       timeSeriesPreparation:tsForecast:bootGaps - Bootstrap is requested
%           for a gap-fitted model.
%     Input:
%       timeSeriesPreparation:tsForecast:badAlpha - alpha is not in (0, 1)
%           (2.3.0; before it gave complex or infinite bounds).
%       An h that is not a positive integer scalar, an alpha that is not a
%       numeric scalar or [], or an option outside its domain is refused
%       by the arguments block with a MATLAB: identifier.
%
%   EXAMPLE
%     % Ten steps ahead of a CSS-fitted AR(1), with 95 % Gaussian intervals.
%     x = filter(1, [1 -0.6], randn(RandStream("twister", "Seed", 4), 200, 1));
%     [yhat, se, lo, hi] = timeSeriesPreparation.tsmodels.tsForecast(timeSeriesPreparation.tsmodels.tsFitArima(x, 1, 0, 0, Method = "css"), 10);
%
%   LIMITATIONS
%     The intervals ignore the uncertainty of the estimated coefficients.
%     The Gaussian interval assumes Gaussian innovations. The bootstrap
%     is not available for gap-fitted models and, without Seed, draws from
%     and advances the global random stream. With fewer than 2 finite
%     residuals in the pool the bootstrap interval is [yhat, yhat], of
%     zero width, without a warning. alpha must be a scalar. Options
%     passed as one struct (inputParser's StructExpand) are no longer
%     accepted; pass name-value pairs.
%
%   REFERENCES
%     G. E. P. Box, G. M. Jenkins, G. C. Reinsel, G. M. Ljung (2015), Time
%     Series Analysis: Forecasting and Control, 5th ed., Wiley.
%     J. Durbin, S. J. Koopman (2012), Time Series Analysis by State Space
%     Methods, 2nd ed., Oxford University Press.
%     P. J. Acklam (2003), An algorithm for computing the inverse normal
%     cumulative distribution function.
%     sigtools v1.3.1 HANDOFF, section 3.
%
%   See also timeSeriesPreparation.tsmodels.tsFitArima, timeSeriesPreparation.tsmodels.tsFitSarima, timeSeriesPreparation.tsmodels.tsIntegrate, timeSeriesPreparation.tsmodels.tsModelDisp.
%
%   ---------------------------------------------------------------------
%   timeSeriesPreparation v4.0.0 | 2026-12-05 14:00 (CET, UTC+01:00) | Matthias Weigelt with the help of Claude Code (Anthropic)

    arguments
        model (1,1) struct
        h (1,1) {mustBeNumeric, mustBeInteger, mustBePositive}
    end
    arguments (Repeating)
        varargin
    end
    [options, dataPairs, leading] = timeSeriesPreparation.internal.optionsEntry( ...
        "tsForecast", ["Bootstrap" "NBoot" "Seed"], varargin, 1);
    alpha = leadingArguments(leading{:});
    data = dataArguments(dataPairs{:});
    if isempty(alpha), alpha = 0.05; end

    doBoot = logical(data.Bootstrap);
    nBoot  = round(data.NBoot);
    seed   = data.Seed;

    % ---- seasonal path: expanded ARMA + combined differencing ----------
    isSeasonal = isfield(model,'arExpanded') && isfield(model,'maExpanded') ...
        && isfield(model,'diffInfo');
    if isSeasonal
        seasonalGaps = isfield(model,'obs') && ~all(model.obs);
        if seasonalGaps
            local_refuseBootstrapWithGaps(doBoot);
            [yhat, se] = local_forecastSarimaKF(model, h);   % d=D=0 guaranteed
            [lo, hi] = local_gaussInterval(yhat, se, alpha);
            return;
        end
        [yhat, se, psiOrig] = local_forecastSarima(model, h);
        if doBoot
            [lo, hi] = local_bootInterval(yhat, psiOrig, local_pool(model), alpha, nBoot, seed);
        else
            [lo, hi] = local_gaussInterval(yhat, se, alpha);
        end
        return;
    end

    p = model.p; q = model.q; d = model.d;
    ar = model.ar(:); ma = model.ma(:); mu = model.mu; s2 = model.sigma2;

    % ---- gap-aware path: forecast from the Kalman state ----------------
    hasGaps = isfield(model,'obs') && ~all(model.obs);
    if hasGaps
        local_refuseBootstrapWithGaps(doBoot);
        [yhat, se] = local_forecastKF(model, h);
        [lo, hi] = local_gaussInterval(yhat, se, alpha);
        return;
    end

    w = model.xd(:);                 % differenced (working) series
    e = model.resid(:);
    n = numel(w);
    y = w - mu;

    % ---- point forecasts on the working (differenced) scale ------------
    if local_isExactModel(model)
        % The Kalman state of the fit, not the scaled standardised
        % innovations of resid (S-004).
        fw = local_kfPoint(ar, ma, y, h) + mu;
    else
        yext = [y; zeros(h,1)];
        eext = [e; zeros(h,1)];
        fw   = zeros(h,1);
        for step = 1:h
            t = n + step;
            pr = 0;
            for i = 1:p, pr = pr + ar(i)*yext(t-i); end
            for j = 1:q, pr = pr + ma(j)*eext(t-j); end
            yext(t) = pr;                % E[future innovation] = 0
            eext(t) = 0;
            fw(step) = pr + mu;
        end
    end

    % ---- MA(inf) psi-weights and working-scale error variance ----------
    psiWork = local_psiWeights(ar, ma, h-1);   % psi(1)=1,...
    varW = s2 * cumsum(psiWork.^2);

    % ---- integrate back to original scale (if differenced) -------------
    if d == 0
        yhat = fw;
        varO = varW;
        psiOrig = psiWork;                     % original-scale psi-weights
    else
        [yhat, varO, psiOrig] = local_integrate(fw, model.x(:), d, s2, psiWork);
    end

    se = sqrt(varO);
    if doBoot
        [lo, hi] = local_bootInterval(yhat, psiOrig, local_pool(model), alpha, nBoot, seed);
    else
        [lo, hi] = local_gaussInterval(yhat, se, alpha);
    end
end

% ======================================================================
function [yhat, se, psiOrig] = local_forecastSarima(model, h)
%   Forecast a multiplicative seasonal ARIMA model.
%
%   Strategy
%   --------
%   1. The stationary part is the fully-expanded ARMA with polynomials
%      arExpanded = 1 - a1 B - ...  and  maExpanded = 1 + b1 B + ...
%      acting on the working series w = model.xd (already (1-B)^d and
%      (1-B^s)^D differenced). Point-forecast w recursively with future
%      innovations set to zero (an exact-ML model: from its Kalman state).
%   2. Re-integrate the forecast path through the combined differencing
%      operator Delta(B) = (1-B)^d (1-B^s)^D, i.e.
%         x_t = w_t + sum_i gc_i x_{t-i},   gc = -Delta(2:end),
%      seeded with the observed tail of model.x.
%   3. Forecast-error variance: original-scale psi-weights
%      psiOrig(B) = psiExpanded(B) / Delta(B), var = sigma^2 cumsum(psiOrig.^2),
%      so the one-step variance equals sigma^2 exactly.
    arc =  model.arExpanded(2:end);  arc = arc(:);   % x_t = sum arc_i x_{t-i}+..
    arc = -arc;                                      % arExpanded is 1 - a1 B..
    mac =  model.maExpanded(2:end);  mac = mac(:);   % + sum mac_j e_{t-j}
    mu  = model.mu; s2 = model.sigma2;

    w = model.xd(:) - mu;
    e = model.resid(:);
    n = numel(w);
    Pd = numel(arc); Qd = numel(mac);

    % ---- point forecast on the working (differenced) scale -------------
    if local_isExactModel(model)            % the Kalman state of the expanded ARMA (S-004)
        fw = local_kfPoint(arc, mac, w, h) + mu;
    else
        wext = [w; zeros(h,1)];
        eext = [e; zeros(h,1)];
        fw   = zeros(h,1);
        for step = 1:h
            t  = n + step;
            pr = 0;
            for i = 1:Pd, pr = pr + arc(i)*wext(t-i); end
            for j = 1:Qd, pr = pr + mac(j)*eext(t-j); end
            wext(t) = pr;                 % E[future innovation] = 0
            eext(t) = 0;
            fw(step) = pr + mu;           % working-scale forecast (mean restored)
        end
    end

    % ---- combined differencing operator Delta(B) ----------------------
    d = model.diffInfo.d; D = model.diffInfo.D; s = model.diffInfo.s;
    delta = 1;
    for i = 1:d, delta = conv(delta, [1; -1]); end
    for i = 1:D
        sd = zeros(s+1,1); sd(1) = 1; sd(s+1) = -1;
        delta = conv(delta, sd);
    end
    gc = -delta(2:end);               % x_t = w_t + sum gc_i x_{t-i}
    gd = numel(gc);

    % ---- re-integrate point forecasts using the observed tail ----------
    if gd == 0
        yhat = fw;
    else
        xhist = model.x(:);
        xbuf  = [xhist; zeros(h,1)];
        base  = numel(xhist);
        for step = 1:h
            t   = base + step;
            acc = fw(step);
            for i = 1:gd, acc = acc + gc(i)*xbuf(t-i); end
            xbuf(t) = acc;
        end
        yhat = xbuf(base+1:base+h);
    end

    % ---- forecast-error variance via original-scale psi-weights --------
    psiWork = local_psiWeights(arc, mac, h-1);   % expanded-ARMA psi, psi(1)=1
    psiOrig = zeros(h,1);
    for k = 1:h
        v = psiWork(k);
        for i = 1:min(gd, k-1), v = v + gc(i)*psiOrig(k-i); end
        psiOrig(k) = v;
    end
    se = sqrt(s2 * cumsum(psiOrig.^2));
end

% ======================================================================
function tf = local_isExactModel(model)
%   True for an exact-ML fit, whose resid are scaled standardised
%   innovations v_t sqrt(s2/F_t) and not the e_t of the MA recursion.
    tf = isfield(model, 'method') && strcmpi(model.method, 'exact');
end

function f = local_kfPoint(ar, ma, y, h)
%   Point forecasts of the zero-mean ARMA(ar, ma) from the Kalman state after
%   filtering the complete working series y (S-004): the exact conditional
%   mean given the finite history.
    [T, RR] = timeSeriesPreparation.internal.armaStateSpace(ar, ma);
    a = timeSeriesPreparation.internal.kalmanFilter(T, RR, y, true(numel(y), 1));
    f = zeros(h,1);
    for step = 1:h
        f(step) = a(1);
        a = T*a;
    end
end

function r = local_pool(model)
%   Residuals for the bootstrap pool: the leading residuals that CSS (and
%   Yule-Walker, 2.3.0) set to zero by construction are no innovations
%   and are left out (N-016).
    r = model.resid(:);
    c = timeSeriesPreparation.internal.nConditioned(model);
    r(1:min(c, numel(r))) = NaN;
end

function local_refuseBootstrapWithGaps(doBoot)
%   The bootstrap needs a complete residual series; gap-fitted models
%   have none.
    if doBoot
        error('timeSeriesPreparation:tsForecast:bootGaps', ...
            ['Bootstrap intervals are not available for gap-fitted models; ', ...
             'use the Gaussian interval (Bootstrap = false).']);
    end
end

function [lo, hi] = local_gaussInterval(yhat, se, alpha)
%   Gaussian (1 - alpha) interval yhat -/+ z se, z the 1 - alpha/2 quantile.
    z  = timeSeriesPreparation.internal.normInv(1 - alpha/2);
    lo = yhat - z.*se;
    hi = yhat + z.*se;
end

function [lo, hi] = local_bootInterval(yhat, psiOrig, resid, alpha, nBoot, seed)
%   Residual-bootstrap prediction interval. The h-step forecast error is the
%   MA(inf) combination  err_k = sum_{j=0}^{k-1} psiOrig_{j+1} * e*_{k-j},
%   where e* are draws (with replacement) from the centred model residuals.
%   The empirical alpha/2 and 1-alpha/2 quantiles of yhat+err define
%   [lo,hi]. Captures non-Gaussian innovation shape (skew, heavy tails).
%   With fewer than 2 finite residuals there is nothing to resample and
%   the interval is [yhat, yhat] (zero width; see LIMITATIONS).
    h = numel(yhat);
    psiOrig = psiOrig(:);
    r = resid(:);
    r = r(isfinite(r));
    r = r - mean(r);                          % centre so the interval is unbiased
    if numel(r) < 2
        lo = yhat; hi = yhat; return;
    end

    if ~isempty(seed)
        rngState = rng; restoreRng = onCleanup(@() rng(rngState)); %#ok<NASGU>
        rng(seed);
    end

    nR = numel(r);
    errs = zeros(nBoot, h);
    for b = 1:nBoot
        estar = r(randi(nR, h, 1));           % h future innovation draws
        for k = 1:h
            % err_k = sum_{j=0}^{k-1} psiOrig(j+1) * estar(k-j)
            errs(b, k) = psiOrig(1:k)' * estar(k:-1:1);
        end
    end

    qlo = local_empQuantile(errs, alpha/2);       % 1xh
    qhi = local_empQuantile(errs, 1 - alpha/2);
    lo = yhat + qlo(:);
    hi = yhat + qhi(:);
end

% ======================================================================
function q = local_empQuantile(X, p)
%   Column-wise empirical quantile (linear interpolation, MATLAB default
%   convention) without the Statistics Toolbox. X is nBoot-by-h, q is 1-by-h.
    X = sort(X, 1);
    n = size(X, 1);
    pos = p*n + 0.5;
    loI = min(max(floor(pos), 1), n);
    hiI = min(loI + 1, n);
    w = min(max(pos - loI, 0), 1);
    q = (1-w).*X(loI, :) + w.*X(hiI, :);
end

% ======================================================================
function [yhat, se] = local_forecastSarimaKF(model, h)
%   Forecast a gapped seasonal ARMA model (d=D=0) from the Kalman state of
%   the fully-expanded ARMA companion form. Filters the missing-data KF to
%   the end of the observed history, then projects the state forward.
    arc = -model.arExpanded(2:end); arc = arc(:);
    mac =  model.maExpanded(2:end); mac = mac(:);
    y   = model.xd(:) - model.mu;         % xd == x (d=D=0) with mean removed
    [yhat, se] = local_projectState(arc, mac, model.mu, model.sigma2, y, model.obs(:), h);
end

% ======================================================================
function [yhat, se] = local_forecastKF(model, h)
%   Forecast an ARMA model with missing samples by running the missing-data
%   Kalman filter to the end of the history, then projecting the state
%   forward. Works on the (d=0) working series; mu is added back.
    y = model.xd(:) - model.mu;           % d=0 guaranteed when gaps present
    [yhat, se] = local_projectState(model.ar(:), model.ma(:), model.mu, model.sigma2, ...
        y, model.obs(:), h);
end

function [yhat, se] = local_projectState(arCoef, maCoef, mu, s2, y, obs, h)
%   Filter y (missing samples: obs false) and project the state h steps:
%   yhat = a(1) + mu, se = sqrt(s2 P(1,1)) at each step.
    [T, RR] = timeSeriesPreparation.internal.armaStateSpace(arCoef, maCoef);
    % the state already holds the 1-step prediction
    [a, P] = timeSeriesPreparation.internal.kalmanFilter(T, RR, y, obs);
    yhat = zeros(h,1); vv = zeros(h,1);
    for step = 1:h
        yhat(step) = a(1) + mu;
        vv(step)   = s2 * P(1,1);         % forecast variance
        a = T*a;                          % advance to next horizon
        P = T*P*T' + RR;
        P = 0.5*(P + P');
    end
    se = sqrt(vv);
end

% ======================================================================
function psi = local_psiWeights(ar, ma, H)
%   MA(inf) psi-weights of an ARMA(p,q) process, psi(1)=psi_0=1.
%   psi_0 = 1; psi_k = sum_i ar_i psi_{k-i} + theta_k
    p = numel(ar); q = numel(ma);
    psi = zeros(H+1, 1); psi(1) = 1;
    for k = 1:H
        v = 0;
        for i = 1:min(p,k), v = v + ar(i)*psi(k-i+1); end
        if k <= q, v = v + ma(k); end
        psi(k+1) = v;
    end
end

% ======================================================================
function [yhat, varO, psiOrig] = local_integrate(fw, xHist, d, s2, psiWork)
%   Undo d-fold differencing on the forecast path and propagate variance.
%   xHist is the observed series x; its last value at each differencing
%   level 0..d-1 seeds the integration.
    H = numel(fw);

    seeds = zeros(d,1);
    tmp = xHist;
    for i = 1:d
        seeds(i) = tmp(end);        % level i-1 last value
        tmp = diff(tmp);
    end

    % point forecasts: integrate d times, seeding with the last level value
    f = fw;
    for i = d:-1:1
        f = seeds(i) + cumsum(f);
    end
    yhat = f;

    % variance: original-scale psi-weights are the d-fold cumulative sum of
    % psiWork
    ipsi = psiWork;
    for i = 1:d
        ipsi = cumsum(ipsi);
    end
    psiOrig = ipsi(1:H);
    varO = s2 * cumsum(psiOrig.^2);
end

% ======================================================================
function mustBeOpenUnitInterval(alpha)
%   alpha in (0, 1), or empty (the default 0.05).
    if ~isempty(alpha) && ~(alpha > 0 && alpha < 1)
        error('timeSeriesPreparation:tsForecast:badAlpha', ...
            'alpha must lie in (0, 1) (coverage 1 - alpha); got %g.', alpha);
    end
end

function alpha = leadingArguments(alpha)
% The optional positional arguments, as the arguments block declared them.
arguments
    alpha {mustBeScalarOrEmpty, mustBeNumeric, mustBeOpenUnitInterval} = 0.05
end
end

function data = dataArguments(data)
% The data this function takes by name: what is no option (options standard, section 2).
arguments
    data.Bootstrap (1,1) {mustBeNumericOrLogical} = false
    data.NBoot (1,1) {mustBeGreaterThanOrEqual(data.NBoot, 100)} = 2000
    data.Seed {mustBeScalarOrEmpty} = []
end
end
