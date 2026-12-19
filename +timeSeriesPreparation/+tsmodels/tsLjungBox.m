function [Q, pValue, df] = tsLjungBox(resid, maxLag, nParam)
%TSLJUNGBOX  Ljung-Box portmanteau test for residual autocorrelation.
%
%   SYNTAX
%     [Q, pValue, df] = timeSeriesPreparation.tsmodels.tsLjungBox(resid)
%     [Q, pValue, df] = timeSeriesPreparation.tsmodels.tsLjungBox(resid, maxLag)
%     [Q, pValue, df] = timeSeriesPreparation.tsmodels.tsLjungBox(resid, maxLag, nParam)
%
%   DESCRIPTION
%     Tests whether the residuals of a fitted model are white, jointly over
%     the first L = maxLag lags: H0 says the innovations are uncorrelated
%     up to lag L. The leading residuals up to the first observed nonzero
%     one (the conditioning samples of a CSS or Yule-Walker fit, also
%     shown as NaN) are dropped, the mean of the observed residuals is
%     removed, and with r_k the sample ACF of tsAcf,
%       Q = N (N + 2) sum_{k=1..L} r_k^2 / (N - k),
%     N the number of observed residuals. NaN residuals inside the series
%     (missing epochs) stay in place, so tsAcf estimates r_k pairwise from
%     the pairs (t, t+k) that are both observed (2.3.0; before, the NaN
%     were deleted and the samples on both sides of a gap were paired as
%     if adjacent). A complete series gives the numbers of v1.3.1.
%     which under H0 is chi-square with df = max(L - nParam, 1) degrees of
%     freedom, nParam = p + q the fitted ARMA parameters. pValue is the
%     upper tail of chi2(df) at Q, computed directly (MATLAB gammainc,
%     'upper'), so p-values far below eps keep their relative accuracy; a
%     small value rejects whiteness. Base MATLAB only.
%
%   INPUTS
%     resid   (:,1) double   -   Residual series; NaN marks a missing
%                                epoch.
%     maxLag  (1,1) double   -   Number of lags L tested; [] or omitted: 20.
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
%     Q is v1.3.1's for a series without inner gaps. The p-value is MATLAB's upper regularised incomplete
%     gamma, full relative accuracy also below eps (2.2.0; v1.3.1 formed
%     1 - CDF, which rounds to 0 there). The chi-square law of Q is
%     asymptotic (Ljung and Box 1978).
%
%   ERRORS
%     Input:
%       timeSeriesPreparation:tsLjungBox:noData - resid has no observed
%           (non-NaN) residual (2.3.0; before Q = 0 and pValue = 1).
%       A non-numeric or complex resid, or a maxLag or nParam that is not
%       a numeric scalar or [], is refused by the arguments block with a
%       MATLAB: identifier.
%
%   EXAMPLE
%     % White noise: the p-value is typically large.
%     e = randn(RandStream("twister", "Seed", 3), 500, 1);
%     [Q, pValue, df] = timeSeriesPreparation.tsmodels.tsLjungBox(e, 20);
%
%   LIMITATIONS
%     Every exact zero before the first nonzero residual is dropped, a
%     genuine zero included. With gaps the ACF is pairwise (tsAcf) and N
%     counts the observed residuals only; the chi-square law then holds
%     only approximately, and a lag without any observed pair makes Q NaN.
%
%   REFERENCES
%     G. M. Ljung, G. E. P. Box (1978), Biometrika 65(2), 297-303.
%     G. E. P. Box, G. M. Jenkins, G. C. Reinsel, Time Series Analysis:
%     Forecasting and Control, Wiley.
%
%   See also timeSeriesPreparation.tsmodels.tsCheckResiduals, timeSeriesPreparation.tsmodels.tsAcf, timeSeriesPreparation.tsmodels.tsModelDisp.
%
%   ---------------------------------------------------------------------
%   timeSeriesPreparation v4.0.0 | 2026-12-05 14:00 (CET, UTC+01:00) | Matthias Weigelt with the help of Claude Code (Anthropic)

    arguments
        resid {mustBeNumeric, mustBeReal}
        maxLag {mustBeScalarOrEmpty, mustBeNumeric} = 20
        nParam {mustBeScalarOrEmpty, mustBeNumeric} = 0
    end

    if isempty(maxLag), maxLag = 20; end
    if isempty(nParam), nParam = 0;  end

    e = resid(:);
    % Trim the leading conditioned residuals (exact zeros, or NaN where a
    % caller marked them missing) up to the first observed nonzero one.
    nz = find(~isnan(e) & e ~= 0, 1, 'first');
    if ~isempty(nz), e = e(nz:end); end
    observed = ~isnan(e);
    N = sum(observed);
    if N == 0
        error('timeSeriesPreparation:tsLjungBox:noData', ...
            'resid has no observed residual (%d values, all NaN).', numel(e));
    end
    % Inner NaN (missing epochs) stay in place: tsAcf pairs only samples
    % that are both observed (pairwise ACF).
    e = e - mean(e(observed));
    maxLag = min(round(maxLag), N-1);

    r = timeSeriesPreparation.tsmodels.tsAcf(e, maxLag); r = r(2:end);   % rho_1..rho_maxLag
    k = (1:maxLag)';
    Q  = N*(N+2) * sum( r.^2 ./ (N - k) );
    df = max(maxLag - nParam, 1);
    pValue = gammainc(Q/2, df/2, 'upper');   % upper tail directly, no 1 - CDF cancellation (S-001)
end
