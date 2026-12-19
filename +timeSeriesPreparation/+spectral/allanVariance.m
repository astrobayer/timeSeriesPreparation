function [tau, avar, adev, info] = allanVariance(x, Fs, m, level)
%ALLANVARIANCE  Overlapping Allan variance and deviation, with confidence bounds and slopes.
%
%   SYNTAX
%     [tau, avar, adev, info] = timeSeriesPreparation.spectral.allanVariance(x, Fs)
%     [tau, avar, adev, info] = timeSeriesPreparation.spectral.allanVariance(x, Fs, m)
%     [tau, avar, adev, info] = timeSeriesPreparation.spectral.allanVariance(x, Fs, m, level)
%
%   DESCRIPTION
%     Fully overlapping Allan variance of rate-type series (IEEE 1139;
%     Riley 2008), one column per channel, through the phase construction
%
%       theta(k) = sum_(j<k) x(j)/Fs,   theta(1) = 0
%       sigma^2(tau) = sum_(i=1..nClusters) (theta(i+2m) - 2 theta(i+m)
%                      + theta(i))^2 / (2 tau^2 nClusters),
%       nClusters = N - 2m + 1,   tau = m/Fs,
%
%     that is, every cluster of theta(1..N+1), as Riley 2008. The input is
%     accumulated in double about its mean, so single and integer inputs
%     are exact.
%
%     Every cluster start is used, which gives far more confidence per tau
%     than non-overlapping blocks of the same record. The confidence bounds
%     use the chi-square construction edf*avar/chi2inv. The chi-square
%     quantiles come from the Wilson-Hilferty approximation through erfinv,
%     so no toolbox is needed. The equivalent degrees of freedom are the
%     noise-agnostic large-sample value edf = 3(N-1)/(2m) - 2(N-2)/N, which
%     is indicative only. The local log-log slope identifies the noise type:
%     white -1/2, flicker 0, random walk +1/2, ramp +1, quantisation -1.
%     The bias instability is 0.664 min(adev) (the IEEE convention).
%
%     The function computes only; plotAllanVariance draws the result
%     (owner decision 2026-09-23, X-02). The numbers are sigtools v1.3.1's
%     apart from the cluster count and the mean removal of 2.2.0.
%
%   INPUTS
%     x        (N,P) double   -   Rate-type series, one column per channel;
%                                 a row vector is one channel.
%     Fs       (1,1) double   Hz  Sampling rate, > 0.
%     m        (K,1) double   -   Cluster factors (averaging factors),
%                                 integers; tau = m/Fs; K is the number of
%                                 averaging times. Entries with N - 2m < 0
%                                 are dropped. [] or omitted: about 100
%                                 log-spaced integers from 1 to
%                                 floor((N-8)/2).
%     level    (1,1) double   -   Confidence level of the bounds, in (0,1);
%                                 [] or omitted: 0.6827 (1 sigma). Called
%                                 ciLevel before 2.3.0.
%
%   OUTPUTS
%     tau   (K,1) double   s        Averaging times used, ascending.
%     avar  (K,P) double   unit^2   Overlapping Allan variance.
%     adev  (K,P) double   unit     Allan deviation, sqrt(avar).
%     info  (1,1) struct   -        Fields: edf (K,1); adevLow, adevHigh
%                                   (K,P), the bounds at level; slope
%                                   (K,P), d log10 adev / d log10 tau;
%                                   biasInstability (1,P), 0.664 min(adev);
%                                   biasInstabilityTau (1,P), s; level, the
%                                   confidence level of the bounds (2.3.0;
%                                   plotAllanVariance takes it as default).
%
%   ACCURACY
%     The estimator is exact arithmetic on the phase sums. The bounds rest on
%     two approximations: the edf formula is noise-type agnostic (Riley 2008
%     gives noise-specific values), and the Wilson-Hilferty chi-square
%     quantile. At the default 1-sigma level that quantile errs by < 0.6 %
%     for edf >= 3. At 95 % its lower 2.5 % quantile errs by 16 % at edf 3,
%     4 % at edf 5 and 0.7 % at edf 10 (measured against an exact quantile,
%     2026-09-23), so the widest-tau bounds are rough. The bounds are
%     sigtools v1.3.1's; TestSigtoolsEquivalence (to 3.0.1) compared them with the
%     archive.
%
%   ERRORS
%     (none)
%     Inputs outside their domain are refused by the arguments block with a
%     MATLAB: identifier.
%
%   EXAMPLE
%     % White noise: the Allan deviation falls with slope -1/2.
%     x = randn(RandStream("twister", "Seed", 1), 10000, 1);
%     [tau, ~, adev, info] = timeSeriesPreparation.spectral.allanVariance(x, 10);
%
%   LIMITATIONS
%     Rate-type (frequency) data only; phase data must be differenced first.
%     NaN is not handled: a NaN poisons every tau whose clusters touch it.
%
%   REFERENCES
%     IEEE Std 1139-2008. W. J. Riley (2008), Handbook of Frequency Stability
%     Analysis, NIST SP 1065. E. B. Wilson, M. M. Hilferty (1931), PNAS 17,
%     684-688.
%
%   See also timeSeriesPreparation.spectral.plotAllanVariance, timeSeriesPreparation.spectral.powerSpectrum, timeSeriesPreparation.spectral.spec2acv.
%
%   ---------------------------------------------------------------------
%   timeSeriesPreparation v4.0.2 | 2026-12-05 14:00 (CET, UTC+01:00) | Matthias Weigelt with the help of Claude Code (Anthropic)

arguments
    x {mustBeNumeric}
    Fs (1,1) double {mustBePositive}
    m {mustBeNumeric} = []
    level {mustBeScalarOrEmpty, mustBeNumeric} = []
end

if isvector(x)
    x = x(:);
end
[N, P] = size(x);

if isempty(m)
    maxM = max(1, floor((N - 8) / 2));
    m = unique(round(logspace(0, log10(maxM), 100)));
end
if isempty(level)
    level = 0.6827; % 1-sigma
end

m = m(:);
m = m(m >= 1 & (N - 2*m) >= 0);              % m = N/2 still has one cluster (Riley) (S-006)
tau = m / Fs;
nTau = numel(m);

avar = nan(nTau, P);
edf  = nan(nTau, 1);

% Accumulate in double about the mean: single loses digits and an integer
% class saturates; the second difference cancels the mean exactly (R-007).
x = double(x); x = x - mean(x, 1);
theta = [zeros(1, P); cumsum(x, 1)] / Fs; % (N+1) x P phase accumulation

for k = 1:nTau
    mk = m(k);
    % every cluster of theta(1..N+1), Riley's N - 2m + 1 (S-006)
    nClusters = N - 2*mk + 1;
    idx = (1:nClusters)';
    d = theta(idx + 2*mk, :) - 2*theta(idx + mk, :) + theta(idx, :);
    avar(k, :) = sum(d.^2, 1) / (2 * tau(k)^2 * nClusters);
    edf(k) = allanEdf(mk, N);
end

adev = sqrt(avar);

% --- confidence bounds via chi-square (Wilson-Hilferty approximation) ---
pOutside = 1 - level;                       % two-tailed probability outside
loQ      = chi2invWilsonHilferty(pOutside/2,   edf);
hiQ      = chi2invWilsonHilferty(1-pOutside/2, edf);
avarLow  = (edf .* avar) ./ hiQ;
avarHigh = (edf .* avar) ./ loQ;
adevLow  = sqrt(avarLow);
adevHigh = sqrt(avarHigh);

% --- local slope on log-log axes, per column ---
logTau = log10(tau);
slope  = zeros(nTau, P);
for p = 1:P
    slope(:, p) = gradient(log10(adev(:, p)), logTau);
end

% --- bias instability: flicker-floor minimum, IEEE-conventional 0.664 scale ---
[minAdev, iMin] = min(adev, [], 1);
biasInstability    = 0.664 * minAdev;
biasInstabilityTau = tau(iMin)';

info = struct( ...
    'edf', edf, ...
    'adevLow', adevLow, 'adevHigh', adevHigh, ...
    'slope', slope, ...
    'biasInstability', biasInstability, ...
    'biasInstabilityTau', biasInstabilityTau, ...
    'level', level);

end

% ------------------------------------------------------------------------
function edf = allanEdf(m, N)
%ALLANEDF Approximate equivalent degrees of freedom for the
%   overlapping Allan variance estimator (large-sample approximation,
%   noise-type agnostic). Clamped to >= 1.
edf = (3*(N-1))/(2*m) - (2*(N-2))/N;
edf = max(edf, 1);
end

% ------------------------------------------------------------------------
function q = chi2invWilsonHilferty(p, k)
%CHI2INVWILSONHILFERTY Wilson-Hilferty approximation of the chi-square inverse CDF.
%   Avoids a Statistics Toolbox dependency; uses erfinv (base MATLAB) to
%   get the standard-normal quantile, then the classical cube-root normal
%   approximation to the chi-square distribution with k degrees of freedom.
z = sqrt(2) * erfinv(2*p - 1);
q = k .* (1 - 2./(9*k) + z .* sqrt(2./(9*k))).^3;
q = max(q, eps);
end
