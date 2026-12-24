function [a, P] = kalmanFilter(T, RR, y, obs)
%KALMANFILTER  Missing-data Kalman filter of an ARMA state space to the end of a record.
%
%   SYNTAX
%     [a, P] = timeSeriesPreparation.internal.kalmanFilter(T, RR, y, obs)
%
%   DESCRIPTION
%     Internal helper of timeSeriesPreparation.tsmodels.tsForecast. Starts
%     from the stationary covariance P = T P T' + RR (the shared solver
%     timeSeriesPreparation.internal.dlyap, tolerance 1e-14, 60 doublings)
%     and a zero state, and runs the filter through y: at an observed
%     sample a full update with the innovation v = y_t - a(1) and gain
%     K = T P(:,1) / P(1,1); at a missing sample (obs false) a prediction
%     only. P is symmetrised after every step. On return a and P are the
%     one-step prediction of the state after the last sample, ready to be
%     projected forward. Moved here in 2.3.0 from tsForecast's three local
%     copies, with the expressions unchanged.
%
%   INPUTS
%     T    (r,r) double    -   Transition matrix (armaStateSpace).
%     RR   (r,r) double    -   State noise covariance per unit sigma^2.
%     y    (n,1) double    -   Zero-mean working series.
%     obs  (n,1) logical   -   true = observed sample.
%
%   OUTPUTS
%     a  (r,1) double   -   Predicted state after the record.
%     P  (r,r) double   -   Its covariance, in units of sigma^2.
%
%   ACCURACY
%     The arithmetic of the sigtools v1.3.1 forecasters, operation for
%     operation.
%
%   ERRORS
%     Numerical (passed through from internal.dlyap):
%       timeSeriesPreparation:dlyap:unstable - T has an eigenvalue on or
%           outside the unit circle.
%
%   EXAMPLE
%     % [T, RR] = timeSeriesPreparation.internal.armaStateSpace(0.5, []);
%     % [a, P] = timeSeriesPreparation.internal.kalmanFilter(T, RR, randn(100, 1), true(100, 1));
%  
%
%   LIMITATIONS
%     No likelihood is accrued; tsFitArima and tsFitSarima keep their own
%     likelihood filters (tsFitArima with a steady-gain shortcut).
%
%   REFERENCES
%     R. H. Jones (1980), Technometrics 22(3), 389-395.
%     J. Durbin, S. J. Koopman (2012), Time Series Analysis by State Space
%     Methods, 2nd ed., Oxford University Press.
%
%   See also timeSeriesPreparation.tsmodels.tsForecast, timeSeriesPreparation.internal.dlyap.
%
%   ---------------------------------------------------------------------
%   timeSeriesPreparation v4.2.0 | 2026-12-05 14:00 (CET, UTC+01:00) | Matthias Weigelt with the help of Claude Code (Anthropic)

    P = timeSeriesPreparation.internal.dlyap(T, RR, 1e-14, 60);   % in units of s2
    a = zeros(size(T, 1), 1);
    for t = 1:numel(y)
        if obs(t)                            % observed: full update
            F = P(1,1);
            v = y(t) - a(1);
            K = (T*P(:,1)) / F;
            a = T*a + K*v;
            P = T*P*T' + RR - (K*F)*K';
        else                                 % missing: predict only
            a = T*a;
            P = T*P*T' + RR;
        end
        P = 0.5*(P + P');
    end
end
