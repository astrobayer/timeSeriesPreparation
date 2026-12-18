function [x, t, info] = synthFromArma(b, a, Fs, N, varargin)
%SYNTHFROMARMA  Generate a stationary ARMA series, without warmup.
%
%   SYNTAX
%     [x, t, info] = timeSeriesPreparation.spectral.synthFromArma(b, a, Fs, N)
%     [x, t, info] = timeSeriesPreparation.spectral.synthFromArma(b, a, Fs, N, NoiseVariance = 2, Seed = 1)
%
%   DESCRIPTION
%     The "arma" path of synthTimeSeries with named inputs (2.3.0): the
%     call equals synthTimeSeries("arma", b, a, Fs, N, ...), bit for bit,
%     and synthTimeSeries documents the method (companion state space,
%     initial state from the stationary covariance).
%
%   INPUTS
%     b   (1,nb+1) double   -    MA (numerator) coefficients, real, finite.
%     a   (1,na+1) double   -    AR (denominator) coefficients, real,
%                                finite.
%     Fs  (1,1) double      Hz   Output sampling rate, > 0, finite.
%     N   (1,1) double      -    Number of samples, positive integer.
%
%   OPTIONS
%     NoiseVariance  (1,1) double   [1]    Driving white-noise variance
%                                          sigma_w^2, > 0.
%     Mean           (1,1) double   [0]    Constant added to the output.
%     Seed           (1,1) double   [[]]   rng seed, restored on exit; [] =
%                                          draw from the global stream.
%     NColumns       (1,1) double   [1]    Number of independent
%                                          realisations, >= 1, rounded.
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
%       b or a outside their domain are refused by synthTimeSeries
%       (validateattributes), options by the arguments block, with a
%       MATLAB: identifier.
%
%   EXAMPLE
%     % 1000 samples of an ARMA(2,2) process at 500 Hz, reproducible.
%     x = timeSeriesPreparation.spectral.synthFromArma([1 -0.5 0.2], [1 -1.2 0.6], 500, 1000, NoiseVariance = 2, Seed = 1);
%
%   LIMITATIONS
%     As synthTimeSeries: Gaussian; slow for very long series.
%
%   REFERENCES
%     A. C. Harvey (1989), Forecasting, Structural Time Series Models and
%     the Kalman Filter, Cambridge University Press.
%
%   See also timeSeriesPreparation.spectral.synthTimeSeries, timeSeriesPreparation.spectral.synthFromPsd, timeSeriesPreparation.spectral.arma2acv.
%
%   ---------------------------------------------------------------------
%   timeSeriesPreparation v4.0.0 | 2026-12-05 14:00 (CET, UTC+01:00) | Matthias Weigelt with the help of Claude Code (Anthropic)

    arguments
        b
        a
        Fs (1,1) {mustBeNumeric, mustBePositive, mustBeFinite}
        N (1,1) {mustBeNumeric, mustBePositive, mustBeInteger}
    end
    arguments (Repeating)
        varargin
    end
    [options, dataPairs] = timeSeriesPreparation.internal.optionsEntry( ...
        "synthFromArma", ["NoiseVariance" "Mean" "Seed" "NColumns"], varargin);
    data = dataArguments(dataPairs{:});
    args = namedargs2cell(rmfield(options, "meta"));
    [x, t, info] = timeSeriesPreparation.spectral.synthTimeSeries("arma", b, a, Fs, N, args{:});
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
