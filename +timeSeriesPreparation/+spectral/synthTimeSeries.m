function [x, t, info] = synthTimeSeries(modelType, fOrB, sOrA, Fs, N, varargin)
%SYNTHTIMESERIES  Generate stationary noise from a PSD or an ARMA model.
%
%   SYNTAX
%     [x, t, info] = timeSeriesPreparation.spectral.synthTimeSeries("psd", f, S, Fs, N)
%     [x, t, info] = timeSeriesPreparation.spectral.synthTimeSeries("arma", b, a, Fs, N)
%     x = timeSeriesPreparation.spectral.synthTimeSeries("psd", f, S, Fs, N, NColumns = 4, Seed = 1)
%
%     synthFromPsd(f, S, Fs, N, ...) and synthFromArma(b, a, Fs, N, ...)
%     are the same two calls with named inputs.
%
%   DESCRIPTION
%     Synthesises N samples of a real, zero-mean Gaussian series at Fs
%     that is stationary from the first sample: there is no filter warmup
%     and no burn-in to discard.
%
%     Model type "psd" uses the randomised-phase spectral representation. The
%     one-sided target S(f) is interpolated onto the rFFT grid
%     f_k = k Fs/N (log-log if the grid is log-spaced and mostly positive,
%     else linear; zero outside [min f, max f]). Each bin gets a complex
%     Gaussian amplitude with E|X_k|^2 = S_k Fs N/2, DC and Nyquist are
%     real with the same E X_k^2 = S_k Fs N/2 (that of a sampled
%     stationary process), and the half-spectrum is inverted with
%     Hermitian symmetry. f must be ascending.
%
%     Model type "arma" runs x[n] = filter(b, a, w[n]), w white with variance
%     NoiseVariance, in Harvey's companion state-space form. The initial
%     state is drawn from the stationary distribution, whose covariance
%     solves the discrete Lyapunov equation (doubling, tolerance 1e-14, 80
%     steps; timeSeriesPreparation.internal.dlyap), factored by Cholesky
%     (eigen-decomposition if not positive definite).
%
%     The PSD scaling matches arma2psd and powerSpectrum: one-sided S with
%     trapz(f,S) equal to the variance, so an arma2psd output fed back in
%     reproduces the spectrum. With Seed, the global generator is seeded
%     by rng(Seed) and restored on exit; without it, the global stream is
%     used and advanced. The two-sided density of arma2psd (Sided "two")
%     is not accepted here; pass the one-sided S.
%
%   INPUTS
%     modelType  (1,1) string   -    "psd" or "arma", case-insensitive.
%     fOrB       (M,1) double   -    "psd": f, frequency grid in Hz, real,
%                                    0 <= f <= Fs/2, ascending, any
%                                    spacing. "arma": b, MA (numerator)
%                                    coefficients, real, finite.
%     sOrA       (M,1) double   -    "psd": S, one-sided PSD (unit^2/Hz),
%                                    or ASD with InputType "asd", real.
%                                    "arma": a, AR (denominator)
%                                    coefficients, real, finite.
%     Fs         (1,1) double   Hz   Output sampling rate, > 0, finite.
%     N          (1,1) double   -    Number of samples, positive integer.
%
%   OPTIONS
%     NoiseVariance  (1,1) double   [1]       Driving white-noise variance
%                                             sigma_w^2 ("arma"), > 0.
%     InputType      (1,1) string   ["psd"]   "psd" or "asd" (S squared
%                                             first; "psd" mode).
%     Mean           (1,1) double   [0]       Constant added to the
%                                             output, finite.
%     Seed           (1,1) double   [[]]      rng seed: the global
%                                             generator is seeded by
%                                             rng(Seed) and its previous
%                                             state restored on exit; [] =
%                                             draw from the global stream,
%                                             which is advanced.
%     NColumns       (1,1) double   [1]       Number of independent
%                                             realisations (columns of x),
%                                             >= 1, rounded.
%
%   OUTPUTS
%     x     (N,C) double   -   Synthesised series, one column per
%                              realisation (C = NColumns), plus Mean.
%     t     (N,1) double   s   Time vector, (0:N-1)'/Fs.
%     info  (1,1) struct   -   Fields: method ('spectral' |
%                              'arma-stationary'); Fs; N; df, Hz;
%                              variance, the target process variance
%                              (trapz(f,S), or sigma_w^2 sum(psi^2) from
%                              2000+ impulse samples), as in arma2acv and
%                              spec2acv; targetVariance (deprecated in
%                              2.3.0, removed in 3.0.0), the same value;
%                              empiricalVariance (mean column variance);
%                              warmupFree (true).
%
%   ACCURACY
%     sigtools HANDOFF section 3 (NumPy re-derivation): the PSD path is
%     unbiased (mean bias about 1e-5, error falling as 1/sqrt(M) over M
%     realisations); the ARMA path variance matches theory; the ratio of
%     first-block to last-block mean square is about 1.00 (no warmup); the
%     Hermitian assembly is correct for even and odd N. A single
%     realisation scatters around the target like any Gaussian estimate.
%     The numbers are sigtools v1.3.1's except the DC and Nyquist bins of
%     the PSD path (2.2.0, N-015; 2.1.0 gave them twice the variance);
%     TestSigtoolsEquivalence (to 3.0.1) compared them with the archive.
%
%   ERRORS
%     Input:
%       timeSeriesPreparation:synthTimeSeries:mode - modelType is not
%           "psd" or "arma".
%       timeSeriesPreparation:synthTimeSeries:sizeMismatch - f and S differ
%           in length ("psd").
%       timeSeriesPreparation:synthTimeSeries:freqRange - an f exceeds
%           Fs/2 ("psd").
%       timeSeriesPreparation:synthTimeSeries:unsortedFrequencies - f is
%           not ascending ("psd"; 2.3.0, before it gave a wrong spectrum
%           and variance).
%       f, S, b or a outside their domain (see INPUTS) are refused by
%       validateattributes, and Fs, N or an option outside its domain by
%       the arguments block, with a MATLAB: identifier.
%     Options:
%       timeSeriesPreparation:synthTimeSeries:badOption - InputType is not
%           "psd" or "asd" (case-insensitive).
%
%   EXAMPLE
%     % 1000 samples of an ARMA(2,2) process at 500 Hz, reproducible.
%     [x, t, info] = timeSeriesPreparation.spectral.synthTimeSeries("arma", [1 -0.5 0.2], [1 -1.2 0.6], 500, 1000, NoiseVariance = 2, Seed = 1);
%
%   LIMITATIONS
%     Gaussian only: non-Gaussian higher moments are not reproduced. The
%     PSD path is periodic with period N (circular), so the ACV wraps
%     around. The draws use the global random stream (rng), not a
%     RandStream argument; Seed makes a call reproducible. The ARMA path
%     loops sample by sample in MATLAB and is slow for very long series.
%
%   REFERENCES
%     M. Shinozuka, G. Deodatis (1991), Appl. Mech. Rev. 44(4), 191-204
%     (spectral representation). A. C. Harvey (1989), Forecasting,
%     Structural Time Series Models and the Kalman Filter, Cambridge
%     University Press (state space). sigtools v1.3.1 HANDOFF
%     (the archive, in docs/dev/inputs to 3.0.1).
%
%   See also timeSeriesPreparation.spectral.synthFromPsd, timeSeriesPreparation.spectral.synthFromArma, timeSeriesPreparation.spectral.arma2psd, timeSeriesPreparation.spectral.psd2arma, timeSeriesPreparation.spectral.spec2acv, timeSeriesPreparation.spectral.powerSpectrum, timeSeriesPreparation.spectral.sfreqz.
%
%   ---------------------------------------------------------------------
%   timeSeriesPreparation v4.0.0 | 2026-12-05 14:00 (CET, UTC+01:00) | Matthias Weigelt with the help of Claude Code (Anthropic)

    arguments
        modelType
        fOrB
        sOrA
        Fs (1,1) {mustBeNumeric, mustBePositive, mustBeFinite}
        N (1,1) {mustBeNumeric, mustBePositive, mustBeInteger}
    end
    arguments (Repeating)
        varargin
    end
    [options, dataPairs] = timeSeriesPreparation.internal.optionsEntry( ...
        "synthTimeSeries", ["NoiseVariance" "Mean" "Seed" "NColumns"], varargin);
    data = dataArguments(dataPairs{:});
    modelType = lower(char(modelType));
    if ~any(strcmp(modelType, {'psd','arma'}))
        error('timeSeriesPreparation:synthTimeSeries:mode', ...
            'First argument (modelType) must be ''psd'' or ''arma''.');
    end
    N = double(N);

    opts = options;
    nColumns = round(opts.NColumns);

    % ---- reproducible RNG (restore global state on exit) ---------------
    if ~isempty(opts.Seed)
        sPrev = rng; restore = onCleanup(@() rng(sPrev)); %#ok<NASGU>
        rng(opts.Seed);
    end

    info = struct('method','', 'Fs', Fs, 'N', N, 'df', Fs/N, ...
                  'targetVariance', NaN, 'empiricalVariance', NaN, ...
                  'warmupFree', true);

    switch modelType
        case 'psd'
            f = fOrB(:);  S = sOrA(:);
            validateattributes(f, {'numeric'}, {'vector','real','nonnegative'}, mfilename, 'f');
            validateattributes(S, {'numeric'}, {'vector','real'}, mfilename, 'S');
            if numel(f) ~= numel(S)
                error('timeSeriesPreparation:synthTimeSeries:sizeMismatch', ...
                    'f and S must have equal length.');
            end
            if any(f > Fs/2 + 10*eps(Fs))
                error('timeSeriesPreparation:synthTimeSeries:freqRange', ...
                    'f must lie within [0, Fs/2].');
            end
            if any(diff(f) < 0)
                % the interpolation takes f(1) and f(end) as the band edges
                % and trapz needs ascending f
                error('timeSeriesPreparation:synthTimeSeries:unsortedFrequencies', ...
                    'f must be ascending; sort f and S together first.');
            end
            if strcmpi(opts.InputType, 'asd'), S = S.^2; end
            S = max(S, 0);
            [x, info] = spectralSynthesis(f, S, Fs, N, nColumns, info);
            info.method = 'spectral';
            info.targetVariance = trapz(f, S);

        case 'arma'
            b = fOrB(:).';  a = sOrA(:).';
            validateattributes(b, {'numeric'}, {'vector','real','finite'}, mfilename, 'b');
            validateattributes(a, {'numeric'}, {'vector','real','finite'}, mfilename, 'a');
            [x, info] = armaSynthesis(b, a, opts.NoiseVariance, N, nColumns, info);
            info.method = 'arma-stationary';
            imp = filter(b, a, [1; zeros(max(2000, 20*numel(a)),1)]);
            info.targetVariance = opts.NoiseVariance * sum(imp.^2);
    end

    x = x + opts.Mean;
    t = (0:N-1)'/Fs;
    info.empiricalVariance = mean(var(x, 0, 1));
    info.variance = info.targetVariance;
end

% ======================================================================
function [x, info] = spectralSynthesis(f, S, Fs, N, nColumns, info)
% Randomized-phase spectral synthesis. Interpolate the one-sided PSD onto
% the rFFT grid, form a complex spectrum with the target magnitude and
% uniform random phases (real DC and Nyquist bins), and inverse-FFT. The
% resulting series is stationary (no warmup) with the target PSD.
    Nf = floor(N/2) + 1;
    fk = (0:Nf-1)' * (Fs/N);

    % interpolate PSD onto the FFT grid (log-log when appropriate)
    Sk = interpolatePsd(f, S, fk);

    df = Fs/N;
    % Bin variance (two-sided) is S/2 * df; the complex Gaussian amplitude
    % with E|X_k|^2 = Sk*Fs*N/2 gives the correct one-sided PSD
    %   Sxx(f_k) = (2/(Fs*N)) |X_k|^2   (interior bins).
    sigmaK = sqrt(Sk * Fs * N / 2);            % per-bin complex std

    x = zeros(N, nColumns);
    for c = 1:nColumns
        re = randn(Nf,1);  im = randn(Nf,1);
        X  = sigmaK .* (re + 1i*im) / sqrt(2); % E|X|^2 = sigmaK^2
        % DC and Nyquist must be real. A sampled stationary process has
        % E X_0^2 = S(0) Fs N / 2 at DC (one-sided S), like the interior bins'
        % E|X_k|^2; 2.1.0 gave them twice that (N-015).
        X(1) = randn * sqrt(Sk(1) * Fs * N / 2);
        if mod(N,2) == 0
            X(Nf) = randn * sqrt(Sk(Nf) * Fs * N / 2);
        end
        x(:,c) = inverseRealFft(X, N);
    end
    info.df = df;
end

% ----------------------------------------------------------------------
function Sk = interpolatePsd(f, S, fk)
% Interpolate a one-sided PSD onto grid fk, zero outside [f(1), f(end)]
% (f ascending), using log-log interpolation when the input grid is
% log-spaced and the spectrum mostly positive.
    Sk = zeros(size(fk));
    inRange = fk >= f(1) & fk <= f(end);
    logSpaced = timeSeriesPreparation.internal.isLogSpacedGrid(f(f > 0));
    mostlyPos = mean(S > 0) > 0.9;
    if logSpaced && mostlyPos
        ok = f > 0 & S > 0;
        idx = inRange & fk > 0;
        Sk(idx) = exp(interp1(log(f(ok)), log(S(ok)), log(fk(idx)), 'linear', -Inf));
        Sk(isinf(Sk)) = 0;
        if fk(1) == 0 && f(1) == 0, Sk(1) = S(1); end
    else
        Sk(inRange) = max(interp1(f, S, fk(inRange), 'linear'), 0);
    end
end

% ----------------------------------------------------------------------
function x = inverseRealFft(X, N)
% Inverse real FFT from a half-spectrum X (length floor(N/2)+1) to a real
% length-N signal, enforcing Hermitian symmetry. Base MATLAB (no irfft).
    Nf = numel(X);
    if mod(N,2) == 0
        fullSpectrum = [X; conj(X(Nf-1:-1:2))];
    else
        fullSpectrum = [X; conj(X(Nf:-1:2))];
    end
    x = real(ifft(fullSpectrum));
end

% ======================================================================
function [x, info] = armaSynthesis(b, a, noiseVariance, N, nColumns, info)
% ARMA synthesis with a stationary initial state (Harvey state space).
% Draw the state at t = 0 ~ N(0, noiseVariance*P) with P the discrete-Lyapunov
% covariance, then run the state recursion. No warmup transient, no
% burn-in discard.
    b = b / a(1);  a = a / a(1);       % b first: a(1) is still the divisor (N-002)
    p = numel(a) - 1;  q = numel(b) - 1;  r = max(p, q+1);

    phi = zeros(r,1);  phi(1:p) = -a(2:p+1).';
    g   = zeros(r,1);  g(1:q+1) = b(:);   % noise loading vector
    T = zeros(r);  T(:,1) = phi;  T(1:r-1, 2:r) = eye(r-1);
    gg = g*g';

    % Stationary state covariance in units of noiseVariance. Tolerance
    % 1e-14 and 80 steps are sigtools v1.3.1 synthTimeSeries' own values
    % (arma2acv uses 1e-15); kept for bit-identical results, see
    % timeSeriesPreparation.internal.dlyap.
    P = timeSeriesPreparation.internal.dlyap(T, gg, 1e-14, 80);
    P = 0.5*(P + P');
    % robust Cholesky of a PSD matrix
    [L, pd] = chol(P + 1e-12*trace(P)/r*eye(r), 'lower');
    if pd > 0
        [U, D] = eig(P); d = max(real(diag(D)), 0);
        L = U * diag(sqrt(d));
    end

    x = zeros(N, nColumns);
    sw = sqrt(noiseVariance);
    for c = 1:nColumns
        state = sw * (L * randn(r,1));         % stationary initial state
        drivingNoise = sw * randn(N,1);        % driving noise
        xc = zeros(N,1);
        for tt = 1:N
            xc(tt) = state(1);                 % y_t = first state
            state  = T*state + g*drivingNoise(tt);   % advance
        end
        x(:,c) = xc;
    end
end

function mustBeTextOption(value, allowed, identifier)
% Short name for the shared validator internal.mustBeTextOption.
    timeSeriesPreparation.internal.mustBeTextOption(value, allowed, identifier);
end

function data = dataArguments(data)
% The data this function takes by name: what is no option (options standard, section 2).
arguments
    data.NoiseVariance (1,1) {mustBeNumeric, mustBePositive} = 1
    data.Mean (1,1) {mustBeNumeric, mustBeFinite} = 0
    data.Seed {mustBeScalarOrEmpty, mustBeNumeric, mustBeFinite} = []
    data.NColumns (1,1) {mustBeNumeric, mustBeGreaterThanOrEqual(data.NColumns, 1)} = 1
end
end
