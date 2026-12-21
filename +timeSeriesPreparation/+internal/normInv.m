function z = normInv(pp)
%NORMINV  Standard-normal quantile by Acklam's rational approximation, elementwise.
%
%   SYNTAX
%     z = timeSeriesPreparation.internal.normInv(pp)
%
%   DESCRIPTION
%     Internal helper of timeSeriesPreparation.tsmodels (tsForecast for the
%     interval quantile, tsCheckResiduals for the Q-Q pairs), so that the
%     package needs no Statistics Toolbox. Three branches: the lower tail
%     pp < 0.02425 and the upper tail pp > 1 - 0.02425 use the rational
%     function in sqrt(-2 log(pp)) resp. sqrt(-2 log(1 - pp)); the central
%     region uses the rational function in (pp - 0.5)^2. The coefficients
%     are Acklam's. Moved here in 2.3.0 from the scalar copy of tsForecast
%     and the vectorised copy of tsCheckResiduals; for a scalar both
%     evaluate the same operations in the same order, so every result is
%     unchanged.
%
%   INPUTS
%     pp  (any size) double   -   Probabilities in (0, 1).
%
%   OUTPUTS
%     z  (size of pp) double   -   Quantiles; NaN for a NaN pp.
%
%   ACCURACY
%     Relative error below 1.15e-9 (Acklam 2003).
%
%   ERRORS
%     (none)
%
%   EXAMPLE
%     % The two-sided 95 % quantile, about 1.959964.
%     % z = timeSeriesPreparation.internal.normInv(0.975)
%
%   LIMITATIONS
%     No refinement step; pp outside (0, 1) gives a complex or infinite z.
%
%   REFERENCES
%     P. J. Acklam (2003), An algorithm for computing the inverse normal
%     cumulative distribution function.
%
%   See also timeSeriesPreparation.tsmodels.tsForecast, timeSeriesPreparation.tsmodels.tsCheckResiduals.
%
%   ---------------------------------------------------------------------
%   timeSeriesPreparation v4.1.0 | 2026-12-05 14:00 (CET, UTC+01:00) | Matthias Weigelt with the help of Claude Code (Anthropic)

    a = [-3.969683028665376e+01  2.209460984245205e+02 -2.759285104469687e+02 ...
          1.383577518672690e+02 -3.066479806614716e+01  2.506628277459239e+00];
    b = [-5.447609879822406e+01  1.615858368580409e+02 -1.556989798598866e+02 ...
          6.680131188771972e+01 -1.328068155288572e+01];
    c = [-7.784894002430293e-03 -3.223964580411365e-01 -2.400758277161838e+00 ...
         -2.549732539343734e+00  4.374664141464968e+00  2.938163982698783e+00];
    dd= [ 7.784695709041462e-03  3.224671290700398e-01  2.445134137142996e+00 ...
          3.754408661907416e+00];
    z = zeros(size(pp));
    pLow = 0.02425; pHigh = 1 - pLow;                % Acklam's branch points
    lo = pp < pLow; hi = pp > pHigh; mid = ~lo & ~hi;
    r = sqrt(-2*log(pp(lo)));
    z(lo) = (((((c(1)*r+c(2)).*r+c(3)).*r+c(4)).*r+c(5)).*r+c(6)) ./ ...
            ((((dd(1)*r+dd(2)).*r+dd(3)).*r+dd(4)).*r+1);
    r = pp(mid) - 0.5; s = r.*r;
    z(mid) = (((((a(1)*s+a(2)).*s+a(3)).*s+a(4)).*s+a(5)).*s+a(6)).*r ./ ...
             (((((b(1)*s+b(2)).*s+b(3)).*s+b(4)).*s+b(5)).*s+1);
    r = sqrt(-2*log(1-pp(hi)));
    z(hi) = -(((((c(1)*r+c(2)).*r+c(3)).*r+c(4)).*r+c(5)).*r+c(6)) ./ ...
             ((((dd(1)*r+dd(2)).*r+dd(3)).*r+dd(4)).*r+1);
end
