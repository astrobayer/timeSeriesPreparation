function out = tsCheckResiduals(model, maxLag)
%TSCHECKRESIDUALS  Residual diagnostics of a fitted ARIMA/SARIMA model: ACF, Ljung-Box, Jarque-Bera.
%
%   SYNTAX
%     out = timeSeriesPreparation.tsmodels.tsCheckResiduals(model)
%     out = timeSeriesPreparation.tsmodels.tsCheckResiduals(model, maxLag)
%
%   DESCRIPTION
%     The numbers behind the standard residual check of a model from
%     tsFitArima, tsFitSarima and their wrappers:
%       - the standardised residuals;
%       - the residual ACF with its white-noise band;
%       - the Ljung-Box p-value ladder over lags 1..L, with degrees of
%         freedom L minus the number of ARMA parameters;
%       - the Jarque-Bera normality test (chi-square, 2 dof);
%       - the normal Q-Q pairs.
%     Since X-02 it draws nothing. plotResiduals draws the four-panel figure
%     from this output (owner decision 2026-09-23, clean break). The numbers
%     are v1.3.1's; the output lost the field figure and gained the Q-Q
%     data qqSample and qqTheoretical, which v1.3.1 computed only for the
%     plot. With a CSS model the leading residuals that CSS fixes at zero
%     (the model's condition, else max(p,q) or the expanded orders) count
%     as missing in every statistic (2.2.0); so do the first p residuals
%     of a Yule-Walker model, which its recursion also fixes at zero
%     (2.3.0). Base MATLAB only.
%
%   INPUTS
%     model   (1,1) struct   -   From tsFitArima, tsFitAR, tsFitMA,
%                                tsFitARMA, tsAutoArima, tsFitSarima or
%                                tsAutoSarima. Fields read: resid; obs
%                                (if present; tsFitArima's (N,1) mask on x
%                                is aligned to resid's last samples); p, q
%                                and, for SARIMA, P, Q; method; condition,
%                                arExpanded, maExpanded (CSS).
%     maxLag  (1,1) double   -   Largest lag of the ACF and of the Ljung-Box
%                                ladder; [] or omitted:
%                                min(20, max(1, floor(nObs/4))). Rounded and
%                                capped at nObs - 1.
%
%   OUTPUTS
%     out  (1,1) struct   -   Fields: resid (N,1) standardised residuals,
%                             NaN at gaps; acf (L,1), lags 1..L; acfConf,
%                             the +/- white-noise band; lags and lbLags
%                             (L,1), both 1..L (the same vector under two
%                             names); lbP and lbQ (L,1), the Ljung-Box
%                             p-values and statistics; jbStat, jbP; qqSample
%                             (nObs,1), the sorted standardised residuals;
%                             qqTheoretical (nObs,1), the normal quantiles at
%                             (k - 0.5)/nObs.
%
%   ACCURACY
%     The Ljung-Box p-values are tsLjungBox's upper tails; the
%     Jarque-Bera p-value is the exact chi2(2) tail exp(-jbStat/2). The
%     normal quantiles
%     use the Acklam rational approximation, whose relative error is below
%     1.15e-9. The numbers are v1.3.1's for an exact-ML model;
%     TestSigtoolsEquivalence (to 3.0.1) held that case bit for bit.
%
%   ERRORS
%     Data (raised by the callees, passed through):
%       timeSeriesPreparation:tsAcf:noData - no residual is observed.
%       timeSeriesPreparation:tsLjungBox:noData - no residual is observed.
%     A model without the field resid, or a maxLag
%     that is not a scalar, is refused by the arguments block or by MATLAB
%     with a MATLAB: identifier.
%
%   EXAMPLE
%     % An AR(1) fit and its residual numbers.
%     x = filter(1, [1 -0.6], randn(RandStream("twister", "Seed", 2), 500, 1));
%     out = timeSeriesPreparation.tsmodels.tsCheckResiduals(timeSeriesPreparation.tsmodels.tsFitAR(x, 1));
%
%   LIMITATIONS
%     The Ljung-Box degrees of freedom subtract p + q (+ P + Q); for lags
%     below that count they are clamped to 1, so the first p-values are
%     not meaningful. With gaps the ACF and the Ljung-Box statistics are
%     pairwise (tsAcf). Until 2.3.0 an exact-ML tsFitArima model with
%     d > 0 failed here (obs and resid of different lengths).
%
%   REFERENCES
%     G. M. Ljung, G. E. P. Box (1978), Biometrika 65(2), 297-303.
%     C. M. Jarque, A. K. Bera (1980), Econ. Lett. 6(3), 255-259.
%     P. J. Acklam (2003), An algorithm for computing the inverse normal
%     cumulative distribution function.
%
%   See also timeSeriesPreparation.tsmodels.plotResiduals, timeSeriesPreparation.tsmodels.tsLjungBox, timeSeriesPreparation.tsmodels.tsAcf, timeSeriesPreparation.tsmodels.tsFitArima.
%
%   ---------------------------------------------------------------------
%   timeSeriesPreparation v4.1.0 | 2026-12-05 14:00 (CET, UTC+01:00) | Matthias Weigelt with the help of Claude Code (Anthropic)

    arguments
        model (1,1) struct
        maxLag {mustBeScalarOrEmpty, mustBeNumeric} = []
    end

    e = model.resid(:);
    obs = true(size(e));
    if isfield(model, 'obs') && ~isempty(model.obs)
        % tsFitArima's obs lies on the raw series x (N samples), resid on
        % the differenced series (N - d): align obs with resid (2.3.0).
        obs = model.obs(:);
        obs = obs(end-numel(e)+1:end);
    end
    % The leading residuals a CSS or Yule-Walker fit fixes at zero are no
    % innovations; they are treated as missing in every statistic below
    % (S-003).
    e(1:min(timeSeriesPreparation.internal.nConditioned(model), numel(e))) = NaN;

    % Standardize the observed residuals (zero-mean, unit-variance view)
    eObs = e(obs & isfinite(e));
    mu = mean(eObs); sd = std(eObs);
    if ~(sd > 0), sd = 1; end
    z = (e - mu) / sd;                        % standardized (NaN stays NaN)

    nObs = numel(eObs);
    if isempty(maxLag)
        maxLag = min(20, max(1, floor(nObs/4)));
    end
    maxLag = min(round(maxLag), nObs - 1);

    nParam = local_paramCount(model);

    % ---- residual ACF ---------------------------------------------------
    [rho, ~, acfConf] = timeSeriesPreparation.tsmodels.tsAcf(e, maxLag);
    acf = rho(2:end);
    lagAxis = (1:maxLag)';

    % ---- Ljung-Box ladder ----------------------------------------------
    lbQ = zeros(maxLag,1); lbP = zeros(maxLag,1);
    for L = 1:maxLag
        [lbQ(L), lbP(L)] = timeSeriesPreparation.tsmodels.tsLjungBox(e, L, nParam);
    end

    % ---- Jarque-Bera normality -----------------------------------------
    zc = eObs - mean(eObs); sdPop = std(eObs, 1);   % population std, as JB uses
    if ~(sdPop > 0), sdPop = 1; end
    zc = zc / sdPop;
    skew = mean(zc.^3);
    kurt = mean(zc.^4);
    jbStat = nObs/6 * (skew^2 + (kurt - 3)^2/4);
    jbP    = exp(-jbStat/2);                  % chi2(2) upper tail, exact (S-001)

    out = struct();
    out.resid   = z;
    out.acf     = acf;
    out.acfConf = acfConf;
    out.lags    = lagAxis;
    out.lbLags  = lagAxis;
    out.lbP     = lbP;
    out.lbQ     = lbQ;
    out.jbStat  = jbStat;
    out.jbP     = jbP;

    % ---- normal Q-Q data (v1.3.1 computed them only for its figure) ------
    out.qqSample      = sort(zc);
    out.qqTheoretical = timeSeriesPreparation.internal.normInv(((1:nObs)' - 0.5)/nObs);
end

% ----------------------------------------------------------------------
function k = local_paramCount(model)
% Number of fitted ARMA parameters (p+q plus seasonal P+Q if SARIMA).
    k = 0;
    if isfield(model,'p'), k = k + model.p; end
    if isfield(model,'q'), k = k + model.q; end
    if isfield(model,'P'), k = k + model.P; end
    if isfield(model,'Q'), k = k + model.Q; end
end
