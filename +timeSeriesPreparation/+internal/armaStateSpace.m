function [T, RR] = armaStateSpace(arCoef, maCoef)
%ARMASTATESPACE  Harvey state-space form of an ARMA model.
%
%   SYNTAX
%     [T, RR] = timeSeriesPreparation.internal.armaStateSpace(arCoef, maCoef)
%
%   DESCRIPTION
%     Internal helper of timeSeriesPreparation.tsmodels (tsFitArima,
%     tsFitSarima, tsForecast). For the ARMA model
%       y_t = sum_i arCoef_i y_(t-i) + e_t + sum_j maCoef_j e_(t-j)
%     it builds the companion (Harvey) state space of dimension
%     r = max(p, q + 1): the transition T with the AR coefficients in its
%     first column and an identity above the diagonal, and the noise
%     covariance RR = R R', R = [1 maCoef 0 ...]' (in units of sigma^2).
%     Moved here in 2.3.0 from five local copies, with the expressions
%     unchanged.
%
%   INPUTS
%     arCoef  (:,1) double   -   AR recursion coefficients (sign as above).
%     maCoef  (:,1) double   -   MA coefficients (1 + maCoef_1 B + ...).
%
%   OUTPUTS
%     T   (r,r) double   -   Transition matrix.
%     RR  (r,r) double   -   State noise covariance per unit sigma^2.
%
%   ACCURACY
%     Exact (assignments only).
%
%   ERRORS
%     (none)
%
%   EXAMPLE
%     % ARMA(1,1): r = 2, T = [0.5 1; 0 0], RR = [1 0.4; 0.4 0.16].
%     % [T, RR] = timeSeriesPreparation.internal.armaStateSpace(0.5, 0.4)
%
%   LIMITATIONS
%     No check of stationarity; the stationary covariance is solved by
%     timeSeriesPreparation.internal.dlyap, which refuses an unstable T.
%
%   REFERENCES
%     J. Durbin, S. J. Koopman (2012), Time Series Analysis by State Space
%     Methods, 2nd ed., Oxford University Press, section 3.4.
%
%   See also timeSeriesPreparation.tsmodels.tsFitArima, timeSeriesPreparation.internal.dlyap.
%
%   ---------------------------------------------------------------------
%   timeSeriesPreparation v2.3.3 | 2026-12-05 14:00 (CET, UTC+01:00) | Matthias Weigelt with the help of Claude Code (Anthropic)

    arCoef = arCoef(:); maCoef = maCoef(:);
    p = numel(arCoef); q = numel(maCoef);
    r = max(p, q+1);
    phi = zeros(r,1); phi(1:p) = arCoef;
    R   = zeros(r,1); R(1) = 1; R(2:1+q) = maCoef;      % [1 th1..thq 0..]'
    T = zeros(r); T(:,1) = phi; T(1:r-1, 2:r) = eye(r-1);
    RR = R*R';
end
