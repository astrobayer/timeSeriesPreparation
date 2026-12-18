function phi = pacf2coef(r)
%PACF2COEF  Durbin-Levinson map from partial autocorrelations to polynomial coefficients.
%
%   SYNTAX
%     phi = timeSeriesPreparation.internal.pacf2coef(r)
%
%   DESCRIPTION
%     Internal helper of timeSeriesPreparation.tsmodels (tsFitArima and
%     tsFitSarima). Maps partial autocorrelations r, each in (-1, 1), to
%     the coefficients phi of the polynomial 1 - phi_1 z - ... - phi_p z^p,
%     which is then stationary (no root inside the unit circle). The
%     recursion is a_k(k) = r(k), a_k(j) = a_(k-1)(j) - r(k) a_(k-1)(k-j).
%     Moved here in 2.3.0 from the two identical local copies, with the
%     expressions unchanged.
%
%   INPUTS
%     r  (:,1) double   -   Partial autocorrelations, |r| < 1.
%
%   OUTPUTS
%     phi  (p,1) double   -   Coefficients, p = numel(r).
%
%   ACCURACY
%     Exact up to rounding; the round trip with its inverse is exact to
%     rounding (sigtools v1.3.1 HANDOFF, section 3).
%
%   ERRORS
%     (none)
%
%   EXAMPLE
%     % One partial autocorrelation is the AR(1) coefficient itself.
%     % phi = timeSeriesPreparation.internal.pacf2coef(0.5)
%
%   LIMITATIONS
%     |r| < 1 is not checked; the callers clamp it to +/-0.999.
%
%   REFERENCES
%     J. Durbin (1960), Rev. Int. Stat. Inst. 28(3), 233-244.
%     J. F. Monahan (1984), Biometrika 71(2), 403-404.
%
%   See also timeSeriesPreparation.tsmodels.tsFitArima, timeSeriesPreparation.tsmodels.tsFitSarima.
%
%   ---------------------------------------------------------------------
%   timeSeriesPreparation v4.0.0 | 2026-12-05 14:00 (CET, UTC+01:00) | Matthias Weigelt with the help of Claude Code (Anthropic)

    r = r(:); p = numel(r);
    a = zeros(p, 1);
    for k = 1:p
        ak = r(k);
        if k > 1
            prev = a(1:k-1);
            a(1:k-1) = prev - ak*flipud(prev);
        end
        a(k) = ak;
    end
    phi = a;
end
