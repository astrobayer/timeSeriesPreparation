function [S, f, info] = arma2psd(b, a, Fs, varargin)
%ARMA2PSD  PSD or ASD, one- or two-sided, of a discrete-time ARMA process.
%
%   SYNTAX
%     [S, f] = timeSeriesPreparation.spectral.arma2psd(b, a, Fs)
%     [S, f, info] = timeSeriesPreparation.spectral.arma2psd(b, a, Fs, NoiseVariance = 2, NFrequencies = 4096)
%
%   DESCRIPTION
%     Returns the spectral density of the stationary ARMA process
%     x[n] = filter(b, a, w[n]), w white with variance sigma_w^2, sampled
%     at Fs. It is the inverse of psd2arma and uses the same scaling,
%
%       S(f) = (2 sigma_w^2/Fs) |H(f)|^2,   H = B(z)/A(z), z = exp(-2i pi f/Fs),
%
%     so that trapz(f, S) is the process variance sigma_w^2 sum(psi^2).
%     H is evaluated with sfreqz on NFrequencies+1 points from 0 to Fs/2,
%     or on the given Frequencies. Output "asd" returns sqrt(S).
%
%     Sided "two" returns the two-sided density S2(f) = S(f)/2 =
%     (sigma_w^2/Fs)|H|^2, still on f >= 0 only; S2(-f) = S2(f) is
%     implied. This is the meaning of Sided "two" in all three spectral
%     functions: psd2arma and spec2acv read such a grid back as the same
%     process (spec2acv also accepts a full grid with f < 0). info.variance
%     is always the trapz of the one-sided PSD, whatever Sided is. The
%     model's roots are reported, not checked: an unstable A still gives a
%     spectrum.
%
%   INPUTS
%     b   (1,nb+1) double   -    MA (numerator) coefficients,
%                                B(z) = b(1) + b(2) z^-1 + ...
%     a   (1,na+1) double   -    AR (denominator) coefficients, a(1)
%                                normally 1.
%     Fs  (1,1) double      Hz   Sampling rate of the process, > 0, finite.
%
%   OPTIONS
%     NFrequencies   (1,1) double   [1024]    Number of intervals of the
%                                             uniform grid; f has
%                                             NFrequencies+1 points from 0
%                                             to Fs/2, >= 2. psd2arma's
%                                             option of the same name is
%                                             the same quantity.
%     Frequencies    (K,1) double   [[]]      Explicit grid in Hz within
%                                             [0, Fs/2], ascending for
%                                             info.variance; overrides
%                                             NFrequencies.
%     NoiseVariance  (1,1) double   [1]       sigma_w^2 of the driving
%                                             noise, > 0.
%     Output         (1,1) string   ["psd"]   "psd" (unit^2/Hz) or "asd"
%                                             (unit/sqrt(Hz)); any letter
%                                             case.
%     Sided          (1,1) string   ["one"]   "one" or "two" (two-sided
%                                             level, half, on f >= 0); any
%                                             letter case.
%     NFreq          (1,1) double   [[]]      (deprecated in 2.3.0,
%                                             removed in 3.0.0) - old name
%                                             of NFrequencies.
%
%   OUTPUTS
%     S     (K,1) double   -    PSD (unit^2/Hz) or ASD (unit/sqrt(Hz)) on f.
%     f     (K,1) double   Hz   Frequency grid, 0 to Fs/2: ascending, or
%                               the given Frequencies as given.
%     info  (1,1) struct   -    Fields: variance (trapz(f,S) of the
%                               one-sided PSD; NaN for a single point),
%                               Poles, Zeros, IsStable, NoiseVariance,
%                               H (K,1) complex response.
%
%   ACCURACY
%     sigtools HANDOFF section 3 (NumPy re-derivation): the Parseval
%     identity trapz(f,S) = sigma_w^2 sum(psi^2) holds to ratio 1.0, up to
%     the trapezoidal quadrature error of the grid. The numbers are
%     sigtools v1.3.1's apart from info.variance with Sided "two"
%     (2.2.0, N-014); TestSigtoolsEquivalence (to 3.0.1) compared them with the
%     archive.
%
%   ERRORS
%     Input:
%       timeSeriesPreparation:arma2psd:freqRange - a Frequencies entry
%           exceeds Fs/2.
%     Options:
%       timeSeriesPreparation:arma2psd:badOption - Output or Sided is not
%           one of its values (case-insensitive), or Frequencies is not
%           empty or a vector of values >= 0.
%       timeSeriesPreparation:arma2psd:aliasConflict - NFrequencies and
%           its deprecated alias NFreq were both given, with different
%           values.
%       Other options outside their domain are refused by the arguments
%       block with a MATLAB: identifier.
%
%   EXAMPLE
%     % PSD of an ARMA(2,2) process at 500 Hz with noise variance 2.
%     [S, f, info] = timeSeriesPreparation.spectral.arma2psd([1 -0.5 0.2], [1 -1.2 0.6], 500, NoiseVariance = 2);
%
%   LIMITATIONS
%     Discrete-time model only; the spectrum is periodic in Fs and is
%     returned up to Fs/2. info.variance is a trapezoidal sum on the
%     chosen grid, so a coarse grid under-resolves sharp peaks, and an
%     unsorted Frequencies grid gives a meaningless info.variance.
%
%   REFERENCES
%     G. E. P. Box, G. M. Jenkins (1970), Time Series Analysis: Forecasting
%     and Control, Holden-Day (ARMA spectrum). sigtools v1.3.1 HANDOFF
%     (the archive, in docs/dev/inputs to 3.0.1), section 5 (PSD scaling).
%
%   See also timeSeriesPreparation.spectral.psd2arma, timeSeriesPreparation.spectral.arma2acv, timeSeriesPreparation.spectral.spec2acv, timeSeriesPreparation.spectral.sfreqz, timeSeriesPreparation.spectral.synthTimeSeries.
%
%   ---------------------------------------------------------------------
%   timeSeriesPreparation v4.0.0 | 2026-12-05 14:00 (CET, UTC+01:00) | Matthias Weigelt with the help of Claude Code (Anthropic)

    arguments
        b {mustBeNumeric}
        a {mustBeNumeric}
        Fs (1,1) {mustBeNumeric, mustBePositive, mustBeFinite}
    end
    arguments (Repeating)
        varargin
    end
    [options, dataPairs] = timeSeriesPreparation.internal.optionsEntry( ...
        "arma2psd", ["NFrequencies" "Frequencies" "NoiseVariance" "NFreq"], varargin);
    data = dataArguments(dataPairs{:});
    b = b(:).';  a = a(:).';
    opts = options;
    opts.NFrequencies = resolveRenamedOption(opts.NFrequencies, 1024, opts.NFreq, ...
        "NFrequencies", "NFreq", "timeSeriesPreparation:arma2psd:aliasConflict");

    if ~isempty(opts.Frequencies)
        f = double(opts.Frequencies(:));
        if any(f > Fs/2 + eps(Fs)*10)
            error('timeSeriesPreparation:arma2psd:freqRange', ...
                'Frequencies must lie within [0, Fs/2].');
        end
    else
        f = linspace(0, Fs/2, round(opts.NFrequencies) + 1).';
    end

    % Digital frequency response H(e^{j w}), w = 2*pi*f/Fs
    H = timeSeriesPreparation.spectral.sfreqz(b, a, f, Fs);

    noiseVariance = opts.NoiseVariance;
    if strcmpi(opts.Sided, 'one')
        S = (2*noiseVariance/Fs) * abs(H).^2;
    else
        S = (noiseVariance/Fs) * abs(H).^2;      % two-sided level
    end

    if strcmpi(opts.Output, 'asd')
        Sout = sqrt(S);
    else
        Sout = S;
    end

    info = struct();
    info.NoiseVariance = noiseVariance;
    info.H = H;
    info.Poles = roots(a);
    info.Zeros = roots(b);
    info.IsStable = all(abs(info.Poles) < 1);
    if numel(f) > 1
        % always the one-sided density, as the help states (N-014)
        info.variance = trapz(f, (2*noiseVariance/Fs) * abs(H).^2);
    else
        info.variance = NaN;
    end

    S = Sout;
end

% ----------------------------------------------------------------------
function mustBeFrequencyGrid(f)
% Empty, or a vector of values >= 0 (v1.3.1's rule).
    if ~isempty(f) && ~(isvector(f) && all(f >= 0))
        error("timeSeriesPreparation:arma2psd:badOption", ...
            "Frequencies must be empty or a vector of values >= 0.");
    end
end

function mustBeTextOption(value, allowed, identifier)
% Short name for the shared validator internal.mustBeTextOption.
    timeSeriesPreparation.internal.mustBeTextOption(value, allowed, identifier);
end

function value = resolveRenamedOption(newValue, newDefault, oldValue, newName, oldName, identifier)
% Short name for the shared alias rule internal.resolveRenamedOption.
    value = timeSeriesPreparation.internal.resolveRenamedOption(newValue, newDefault, ...
        oldValue, newName, oldName, identifier);
end

function data = dataArguments(data)
% The data this function takes by name: what is no option (options standard, section 2).
arguments
    data.NFrequencies (1,1) {mustBeNumeric,  mustBeGreaterThanOrEqual(data.NFrequencies, 2)} = 1024
    data.Frequencies {mustBeFrequencyGrid} = []
    data.NoiseVariance (1,1) {mustBeNumeric, mustBePositive} = 1
    data.NFreq {mustBeScalarOrEmpty, mustBeNumeric,  mustBeGreaterThanOrEqual(data.NFreq, 2)} = []
end
end
