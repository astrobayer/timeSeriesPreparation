function [Q, pValue, df] = tsLjungBox(resid, lags, nParam)
%TSLJUNGBOX  Ljung-Box portmanteau test for residual autocorrelation.
%
%   SYNTAX
%     [Q, pValue, df] = timeSeriesPreparation.tsmodels.tsLjungBox(resid)
%     [Q, pValue, df] = timeSeriesPreparation.tsmodels.tsLjungBox(resid, lags)
%     [Q, pValue, df] = timeSeriesPreparation.tsmodels.tsLjungBox(resid, lags, nParam)
%
%   DESCRIPTION
%     Tests whether the residuals of a fitted model are white, jointly over
%     the first L lags: H0 says the innovations are uncorrelated up to lag
%     L. NaN residuals (missing epochs) and leading exact zeros (the
%     conditioning samples of a CSS fit) are dropped, the mean is removed,
%     and with r_k the sample ACF of tsAcf,
%       Q = N (N + 2) sum_{k=1..L} r_k^2 / (N - k),
%     which under H0 is chi-square with df = max(L - nParam, 1) degrees of
%     freedom, nParam = p + q the fitted ARMA parameters. pValue is the
%     upper tail of chi2(df) at Q, computed directly (MATLAB gammainc,
%     'upper'), so p-values far below eps keep their relative accuracy; a
%     small value rejects whiteness. Base MATLAB only.
%
%   INPUTS
%     resid   (:,1) double   -   Residual series; NaN marks a missing
%                                epoch.
%     lags    (1,1) double   -   Number of lags L tested; [] or omitted: 20.
%                                Rounded and capped at N - 1.
%     nParam  (1,1) double   -   Fitted parameter count p + q, subtracted
%                                from the degrees of freedom; [] or
%                                omitted: 0.
%
%   OUTPUTS
%     Q       (1,1) double   -   Ljung-Box statistic.
%     pValue  (1,1) double   -   Upper-tail p-value, P(chi2(df) > Q).
%     df      (1,1) double   -   Degrees of freedom, max(L - nParam, 1).
%
%   ACCURACY
%     Q is v1.3.1's. The p-value is MATLAB's upper regularised incomplete
%     gamma, full relative accuracy also below eps (2.2.0; v1.3.1 formed
%     1 - CDF, which rounds to 0 there). The chi-square law of Q is
%     asymptotic (Ljung and Box 1978).
%
%   ERRORS
%     (none)
%     A non-numeric or complex resid, or a lags or nParam that is not a
%     numeric scalar or [], is refused by the arguments block with a
%     MATLAB: identifier.
%
%   EXAMPLE
%     % White noise: the p-value is typically large.
%     e = randn(RandStream("twister", "Seed", 3), 500, 1);
%     [Q, pValue, df] = timeSeriesPreparation.tsmodels.tsLjungBox(e, 20);
%
%   LIMITATIONS
%     Every exact zero before the first nonzero residual is dropped, a
%     genuine zero included. With gaps the ACF is pairwise (tsAcf) and N
%     counts the observed residuals only.
%
%   REFERENCES
%     G. M. Ljung, G. E. P. Box (1978), Biometrika 65(2), 297-303.
%     G. E. P. Box, G. M. Jenkins, G. C. Reinsel, Time Series Analysis:
%     Forecasting and Control, Wiley.
%
%   See also timeSeriesPreparation.tsmodels.tsCheckResiduals, timeSeriesPreparation.tsmodels.tsAcf, timeSeriesPreparation.tsmodels.tsModelDisp.
%
%   ---------------------------------------------------------------------
%   timeSeriesPreparation v2.2.1 | 2026-09-23 12:00 (CEST, UTC+02:00) | Matthias Weigelt with the help of Claude Code (Anthropic)

    arguments
        resid {mustBeNumeric, mustBeReal}
        lags {mustBeScalarOrEmpty, mustBeNumeric} = 20
        nParam {mustBeScalarOrEmpty, mustBeNumeric} = 0
    end

    if isempty(lags),   lags = 20;   end
    if isempty(nParam), nParam = 0;  end

    e = resid(:);
    e = e(~isnan(e));                         % drop missing-timestamp residuals
    nz = find(e ~= 0, 1, 'first');            % trim leading conditioned zeros
    if ~isempty(nz), e = e(nz:end); end
    e = e - mean(e);
    N = numel(e);
    lags = min(round(lags), N-1);

    r = timeSeriesPreparation.tsmodels.tsAcf(e, lags); r = r(2:end);         % rho_1..rho_lags
    k = (1:lags)';
    Q  = N*(N+2) * sum( r.^2 ./ (N - k) );
    df = max(lags - nParam, 1);
    pValue = gammainc(Q/2, df/2, 'upper');   % upper tail directly, no 1 - CDF cancellation (S-001)
end
