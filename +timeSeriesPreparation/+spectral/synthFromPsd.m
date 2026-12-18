function [x, t, info] = synthFromPsd(f, S, Fs, N, varargin)
%SYNTHFROMPSD  Generate stationary Gaussian noise with a given one-sided PSD.
%
%   SYNTAX
%     [x, t, info] = timeSeriesPreparation.spectral.synthFromPsd(f, S, Fs, N)
%     [x, t, info] = timeSeriesPreparation.spectral.synthFromPsd(f, S, Fs, N, NColumns = 4, Seed = 1)
%
%   DESCRIPTION
%     The "psd" path of synthTimeSeries with named inputs (2.3.0): the
%     call equals synthTimeSeries("psd", f, S, Fs, N, ...), bit for bit,
%     and synthTimeSeries documents the method (randomised-phase spectral
%     representation on the rFFT grid, no warmup).
%
%   INPUTS
%     f   (M,1) double   Hz   Frequency grid, real, 0 <= f <= Fs/2,
%                             ascending, any spacing.
%     S   (M,1) double   -    One-sided PSD (unit^2/Hz), or ASD
%                             (unit/sqrt(Hz)) with InputType "asd".
%     Fs  (1,1) double   Hz   Output sampling rate, > 0, finite.
%     N   (1,1) double   -    Number of samples, positive integer.
%
%   OPTIONS
%     InputType  (1,1) string   ["psd"]   "psd" or "asd" (S squared
%                                         first).
%     Mean       (1,1) double   [0]       Constant added to the output.
%     Seed       (1,1) double   [[]]      rng seed, restored on exit; [] =
%                                         draw from the global stream.
%     NColumns   (1,1) double   [1]       Number of independent
%                                         realisations, >= 1, rounded.
%
%   OUTPUTS
%     x     (N,C) double   -   Synthesised series, C = NColumns.
%     t     (N,1) double   s   Time vector, (0:N-1)'/Fs.
%     info  (1,1) struct   -   As synthTimeSeries.
%
%   ACCURACY
%     That of synthTimeSeries; the wrapper adds no arithmetic.
%
%   ERRORS
%     Input:
%       Raised by synthTimeSeries with its identifiers (sizeMismatch,
%       freqRange, unsortedFrequencies, badOption); options outside their
%       domain are refused by the arguments block with a MATLAB:
%       identifier.
%
%   EXAMPLE
%     % 4096 samples at 10 Hz of a Lorentzian PSD, reproducible.
%     f = linspace(0, 5, 501)';
%     x = timeSeriesPreparation.spectral.synthFromPsd(f, 1 ./ (1 + (f/0.5).^2), 10, 4096, Seed = 1);
%
%   LIMITATIONS
%     As synthTimeSeries: Gaussian, circular (period N).
%
%   REFERENCES
%     M. Shinozuka, G. Deodatis (1991), Appl. Mech. Rev. 44(4), 191-204.
%
%   See also timeSeriesPreparation.spectral.synthTimeSeries, timeSeriesPreparation.spectral.synthFromArma, timeSeriesPreparation.spectral.arma2psd.
%
%   ---------------------------------------------------------------------
%   timeSeriesPreparation v4.0.0 | 2026-12-05 14:00 (CET, UTC+01:00) | Matthias Weigelt with the help of Claude Code (Anthropic)

    arguments
        f
        S
        Fs (1,1) {mustBeNumeric, mustBePositive, mustBeFinite}
        N (1,1) {mustBeNumeric, mustBePositive, mustBeInteger}
    end
    arguments (Repeating)
        varargin
    end
    [options, dataPairs] = timeSeriesPreparation.internal.optionsEntry( ...
        "synthFromPsd", ["Mean" "Seed" "NColumns"], varargin);
    data = dataArguments(dataPairs{:});
    args = namedargs2cell(rmfield(options, "meta"));
    [x, t, info] = timeSeriesPreparation.spectral.synthTimeSeries("psd", f, S, Fs, N, args{:});
end

function data = dataArguments(data)
% The data this function takes by name: what is no option (options standard, section 2).
arguments
    data.Mean (1,1) {mustBeNumeric, mustBeFinite} = 0
    data.Seed {mustBeScalarOrEmpty, mustBeNumeric, mustBeFinite} = []
    data.NColumns (1,1) {mustBeNumeric, mustBeGreaterThanOrEqual(data.NColumns, 1)} = 1
end
end
