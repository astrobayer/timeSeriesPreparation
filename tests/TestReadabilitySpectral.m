classdef TestReadabilitySpectral < matlab.unittest.TestCase
%TESTREADABILITYSPECTRAL  Regression tests for the readability review of +spectral (release 2.3.0).
%
%   DESCRIPTION
%     The readability review of 2.2.1 renamed options and output fields of
%     timeSeriesPreparation.spectral, unified the text-option rule, and
%     flagged suspected numerical defects. This class checks that every
%     deprecated alias gives the same result as its new name and that
%     giving both with different values is refused; that the renamed
%     fields carry the old value; and, for each suspect, either the fix
%     (a test that fails on 2.2.1) or the documented behaviour. Oracles:
%     the same call under the old name, bit-identity between equivalent
%     inputs (2 S2 = S exactly in floating point), and the reported fit
%     metric of psd2arma itself.
%
%   COVERAGE
%     contract    - aliases NBootstrap, NAvg, UniformTol, WindowParam
%                   (powerSpectrum), CiLevel (plotAllanVariance), Confidence
%                   (plotPowerSpectrum), Window, WindowParam, GridTol
%                   (spec2acv), NFreq (arma2psd), NFFT (psd2arma), each
%                   equal to its new name and refused with aliasConflict
%                   when both differ; renamed fields integralTimescale,
%                   variance (spec2acv, synthTimeSeries), fapLevels.power
%                   and .amplitude; allanVariance info.level as the plot's
%                   default; [] as "not set" in spec2acv; any letter case of
%                   text options; psd2arma Order validation and OrderInfo
%                   fields; synthFromPsd and synthFromArma equal
%                   synthTimeSeries; a matrix x refused by powerSpectrum.
%     reference   - suspects fixed: spec2acv Sided "two" on f >= 0 equals
%                   the one-sided result; powerSpectrum int64 GPS ns equals
%                   double seconds; psd2arma "tol" order meets Tol in the
%                   reported metric for a target below eps.
%     robustness  - suspects fixed or pinned: synthTimeSeries refuses an
%                   unsorted f; FAP levels with the minimum of 8 samples
%                   (the removed N > 5 test was dead); arma2acv IsStable is
%                   always true, an unstable model is refused.
%
%   ---------------------------------------------------------------------
%   timeSeriesPreparation v4.0.2 | 2026-12-05 14:00 (CET, UTC+01:00) | Matthias Weigelt with the help of Claude Code (Anthropic)

    methods (Test, TestTags = {'contract'})

        function powerSpectrumNBootAlias(tc)
            [t, y] = unevenSeries();
            f = @(varargin) timeSeriesPreparation.spectral.powerSpectrum(t, y, ...
                "FAP", 0.05, "FAPMethod", "bootstrap", varargin{:});
            rng(7, "twister"); specNew = f("NBoot", 200);
            rng(7, "twister"); specOld = f("NBootstrap", 200);
            tc.verifyEqual(specOld, specNew);
            tc.verifyError(@() f("NBoot", 300, "NBootstrap", 200), ...
                "timeSeriesPreparation:powerSpectrum:aliasConflict");
        end

        function powerSpectrumWelchAveragesAlias(tc)
            y = randn(RandStream("twister", "Seed", 2), 2048, 1);
            f = @(varargin) timeSeriesPreparation.spectral.powerSpectrum(20, y, varargin{:});
            tc.verifyEqual(f("NAvg", 8), f("WelchAverages", 8));
            tc.verifyError(@() f("WelchAverages", 4, "NAvg", 8), ...
                "timeSeriesPreparation:powerSpectrum:aliasConflict");
        end

        function powerSpectrumUniformGridToleranceAlias(tc)
            t = (0:999)'/10 + 1e-5*sin((0:999)');     % jitter 1e-4 of the step
            y = sin(2*pi*1.1*t);
            f = @(varargin) timeSeriesPreparation.spectral.powerSpectrum(t, y, varargin{:});
            specNew = f("UniformGridTolerance", 1e-3);
            tc.verifyEqual(f("UniformTol", 1e-3), specNew);
            tc.verifyEqual(specNew.method, 'fft');
            tc.verifyError(@() f("UniformGridTolerance", 1e-2, "UniformTol", 1e-3), ...
                "timeSeriesPreparation:powerSpectrum:aliasConflict");
        end

        function powerSpectrumWindowParameterAlias(tc)
            y = randn(RandStream("twister", "Seed", 3), 1024, 1);
            f = @(varargin) timeSeriesPreparation.spectral.powerSpectrum(10, y, ...
                "Window", "kaiser", varargin{:});
            tc.verifyEqual(f("WindowParam", 5), f("WindowParameter", 5));
            tc.verifyNotEqual(f("WindowParameter", 5).power, f().power);
            tc.verifyError(@() f("WindowParameter", 4, "WindowParam", 5), ...
                "timeSeriesPreparation:powerSpectrum:aliasConflict");
        end

        function plotAllanVarianceLevelAlias(tc)
            x = randn(RandStream("twister", "Seed", 4), 4000, 1);
            [tau, ~, adev, info] = timeSeriesPreparation.spectral.allanVariance(x, 10, [], 0.95);
            tc.verifyEqual(info.level, 0.95);
            plotTitle = @(varargin) titleOf(tc, @(ax) ...
                timeSeriesPreparation.spectral.plotAllanVariance(tau, adev, info, ...
                "Axes", ax, varargin{:}));
            tc.verifyEqual(plotTitle(), 'Allan Deviation (95% CI shaded)');   % info.level
            tc.verifyEqual(plotTitle("CiLevel", 0.9), plotTitle("Level", 0.9));
            tc.verifyError(@() timeSeriesPreparation.spectral.plotAllanVariance(tau, adev, ...
                info, Level = 0.9, CiLevel = 0.8), ...
                "timeSeriesPreparation:plotAllanVariance:aliasConflict");
        end

        function plotPowerSpectrumLevelAlias(tc)
            y = randn(RandStream("twister", "Seed", 5), 2048, 1);
            spec = timeSeriesPreparation.spectral.powerSpectrum(10, y, WelchAverages = 8);
            bars = @(varargin) ciBarsOf(tc, spec, varargin{:});
            barsNew = bars("Level", 0.9);
            tc.verifyNotEmpty(barsNew);
            tc.verifyEqual(bars("Confidence", 0.9), barsNew);
            tc.verifyError(@() timeSeriesPreparation.spectral.plotPowerSpectrum(spec, ...
                Level = 0.9, Confidence = 0.8), ...
                "timeSeriesPreparation:plotPowerSpectrum:aliasConflict");
        end

        function spec2acvTaperAliases(tc)
            [f, S] = lorentzian();
            g = @(varargin) outputsOf(3, @() ...
                timeSeriesPreparation.spectral.spec2acv(f, S, varargin{:}));
            tc.verifyEqual(g("Window", "tukey", "WindowParam", 0.25), ...
                g("Taper", "tukey", "TaperParameter", 0.25));
            tc.verifyEqual(g("GridTol", 1e-4), g("UniformGridTolerance", 1e-4));
            id = "timeSeriesPreparation:spec2acv:aliasConflict";
            tc.verifyError(@() g("Taper", "hann", "Window", "tukey"), id);
            tc.verifyError(@() g("Taper", "tukey", "TaperParameter", 0.3, ...
                "WindowParam", 0.25), id);
            tc.verifyError(@() g("UniformGridTolerance", 1e-3, "GridTol", 1e-4), id);
        end

        function arma2psdNFrequenciesAlias(tc)
            g = @(varargin) outputsOf(3, @() ...
                timeSeriesPreparation.spectral.arma2psd([1 0.4], [1 -0.5], 10, varargin{:}));
            tc.verifyEqual(g("NFreq", 512), g("NFrequencies", 512));
            tc.verifyError(@() g("NFrequencies", 256, "NFreq", 512), ...
                "timeSeriesPreparation:arma2psd:aliasConflict");
        end

        function psd2armaNFrequenciesAlias(tc)
            f = logspace(-2, 2, 200)'; S = 1 ./ (1 + (f/5).^2).^2;
            g = @(varargin) outputsOf(3, @() ...
                timeSeriesPreparation.spectral.psd2arma(f, S, 500, "Order", [4 4], varargin{:}));
            outNew = g("NFrequencies", 1024);
            tc.verifyEqual(g("NFFT", 1024), outNew);
            tc.verifySize(outNew{3}.fGrid, [1025 1]);
            tc.verifyError(@() g("NFrequencies", 512, "NFFT", 1024), ...
                "timeSeriesPreparation:psd2arma:aliasConflict");
        end

        function renamedFieldsCarryOldValues(tc)
            [~, ~, iAcv] = timeSeriesPreparation.spectral.arma2acv([1 0.4], [1 -0.5], 30, Fs = 10);
            tc.verifyEqual(iAcv.integralTimescale, iAcv.integralTime);
            [f, S] = lorentzian();
            [~, ~, iSpec] = timeSeriesPreparation.spectral.spec2acv(f, S);
            tc.verifyEqual(iSpec.variance, iSpec.varOut);
            [~, ~, iSyn] = timeSeriesPreparation.spectral.synthTimeSeries("psd", f, S, 10, 256, ...
                Seed = 1);
            tc.verifyEqual(iSyn.variance, iSyn.targetVariance);
            [t, y] = unevenSeries();
            spec = timeSeriesPreparation.spectral.powerSpectrum(t, y, FAP = [0.05 0.01]);
            tc.verifyEqual(spec.fapLevels.power, spec.fapLevels.psd);
            tc.verifyEqual(spec.fapLevels.amplitude, spec.fapLevels.amp);
        end

        function spec2acvEmptyMeansNotSet(tc)
            [f, S] = lorentzian();
            g = @(varargin) outputsOf(3, @() ...
                timeSeriesPreparation.spectral.spec2acv(f, S, varargin{:}));
            tc.verifyEqual(g("DOF", []), g());
            tc.verifyEqual(g("DOF", NaN), g());
            tc.verifyEqual(g("Smooth", "boxcar", "SmoothWidth", []), ...
                g("Smooth", "boxcar", "SmoothWidth", Inf));
            tc.verifyEqual(g("Taper", "gauss", "TaperParameter", []), ...
                g("Taper", "gauss", "TaperParameter", NaN));
            tc.verifyEqual(g("Taper", "gauss", "TaperParameter", []), ...
                g("Taper", "gauss", "TaperParameter", 2.5));
        end

        function textOptionsAnyLetterCase(tc)
            [f, S] = lorentzian();
            tc.verifyEqual(timeSeriesPreparation.spectral.spec2acv(f, S, Output = "ACF"), ...
                timeSeriesPreparation.spectral.spec2acv(f, S, Output = "acf"));
            fl = logspace(-2, 2, 200)'; Sl = 1 ./ (1 + (fl/5).^2).^2;
            [b1, a1] = timeSeriesPreparation.spectral.psd2arma(fl, Sl, 500, Order = [4 4], ...
                Method = "STMCB", Sided = "One");
            [b2, a2] = timeSeriesPreparation.spectral.psd2arma(fl, Sl, 500, Order = [4 4], ...
                Method = "stmcb", Sided = "one");
            tc.verifyEqual([b1 a1], [b2 a2]);
            % 4.0.0: a text option outside its set is the options engine's badValue
            % (its validator moved into the schema; ci-admin's options standard, R6)
            tc.verifyError(@() timeSeriesPreparation.spectral.spec2acv(f, S, Output = "acx"), ...
                "timeSeriesPreparation:options:badValue");
            tc.verifyError(@() timeSeriesPreparation.spectral.psd2arma(fl, Sl, 500, ...
                Sided = "three"), "timeSeriesPreparation:options:badValue");
        end

        function psd2armaOrderValidated(tc)
            f = logspace(-2, 2, 200)'; S = 1 ./ (1 + (f/5).^2).^2;
            p = @(order) timeSeriesPreparation.spectral.psd2arma(f, S, 500, Order = order);
            % 4.0.0: the schema runs the order rule, the engine raises badValue
            tc.verifyError(@() p("foo"), "timeSeriesPreparation:options:badValue");
            tc.verifyError(@() p(8), "timeSeriesPreparation:options:badValue");
            tc.verifyError(@() p([4 -1]), "timeSeriesPreparation:options:badValue");
            [~, ~, res] = timeSeriesPreparation.spectral.psd2arma(f, S, 500, Order = [4 4]);
            tc.verifyEqual(sort(string(fieldnames(res.OrderInfo)))', ...
                sort(["na" "nb" "searched" "rmsErrDb" "aic"]));
            tc.verifyTrue(isnan(res.OrderInfo.rmsErrDb) && isnan(res.OrderInfo.aic));
        end

        function synthWrappersEqualSynthTimeSeries(tc)
            [f, S] = lorentzian();
            tc.verifyEqual( ...
                outputsOf(3, @() timeSeriesPreparation.spectral.synthFromPsd(f, S, 10, 500, ...
                    Seed = 3, NColumns = 2)), ...
                outputsOf(3, @() timeSeriesPreparation.spectral.synthTimeSeries("psd", f, S, ...
                    10, 500, Seed = 3, NColumns = 2)));
            tc.verifyEqual( ...
                outputsOf(3, @() timeSeriesPreparation.spectral.synthFromArma([1 0.4], ...
                    [1 -0.5 0.2], 10, 500, Seed = 4, NoiseVariance = 0.5)), ...
                outputsOf(3, @() timeSeriesPreparation.spectral.synthTimeSeries("arma", ...
                    [1 0.4], [1 -0.5 0.2], 10, 500, Seed = 4, NoiseVariance = 0.5)));
        end

        function powerSpectrumRefusesMatrix(tc)
            tc.verifyError(@() timeSeriesPreparation.spectral.powerSpectrum(10, ones(64, 2)), ...
                "MATLAB:validators:mustBeVector");
        end
    end

    methods (Test, TestTags = {'reference'})

        function spec2acvTwoSidedOnPositiveGrid(tc)
            % arma2psd's two-sided level on f >= 0, read back by spec2acv
            % with Sided "two", is the same process as the one-sided PSD:
            % 2 S2 = S holds bit for bit (scaling by 2 is exact). 2.2.1
            % did not double the positive bins and gave half the variance.
            b = [1 0.4]; a = [1 -0.8]; Fs = 10;
            [S1, f] = timeSeriesPreparation.spectral.arma2psd(b, a, Fs, NFrequencies = 4096);
            S2 = timeSeriesPreparation.spectral.arma2psd(b, a, Fs, NFrequencies = 4096, ...
                Sided = "two");
            [R1, l1, i1] = timeSeriesPreparation.spectral.spec2acv(f, S1);
            [R2, l2, i2] = timeSeriesPreparation.spectral.spec2acv(f, S2, Sided = "two");
            tc.verifyEqual(R2, R1);
            tc.verifyEqual(l2, l1);
            tc.verifyEqual(i2, i1);
            gamma0 = timeSeriesPreparation.spectral.arma2acv(b, a, 0);
            tc.verifyEqual(i2.variance, gamma0, "RelTol", 1e-3);
        end

        function powerSpectrumInt64GpsNs(tc)
            % int64 GPS ns stamps give the spectrum of the same stamps in
            % double seconds; 2.2.1 read them as seconds (frequencies 1e9
            % too small).
            N = 400;
            tSeconds = (0:N-1)' / 10;
            tGpsNs = int64(1400000000000000000) + int64(0:N-1)' * int64(100000000);
            y = sin(2*pi*1.3*tSeconds) + 0.1*randn(RandStream("twister", "Seed", 6), N, 1);
            specNs = timeSeriesPreparation.spectral.powerSpectrum(tGpsNs, y);
            specS = timeSeriesPreparation.spectral.powerSpectrum(tSeconds, y);
            tc.verifyEqual(specNs.fs, 10, "RelTol", 1e-12);
            tc.verifyEqual(specNs.frequency, specS.frequency, "RelTol", 1e-12);
            tc.verifyEqual(specNs.power, specS.power, "RelTol", 1e-12);
        end

        function psd2armaTolMetInReportedMetric(tc)
            % A target 1e-20 below unit scale has |Hd|^2 < eps everywhere.
            % 2.2.1 scored every order 0 dB against an absolute eps floor
            % and kept order 1, whose reported RMSErrorDb is about 4.3 dB
            % (NumPy port of the code, 2026-12-05). The score is now
            % relative to the target's peak: the order kept meets Tol in
            % the reported metric, which never exceeds the score.
            f = logspace(-2, 2, 500)'; S = 1 ./ (1 + (f/5).^2).^2;
            for scale = [1 1e-20]
                [~, ~, res] = timeSeriesPreparation.spectral.psd2arma(f, scale*S, 500);
                tc.verifyGreaterThan(res.OrderInfo.na, 1, "scale " + scale);
                tc.verifyLessThanOrEqual(res.RMSErrorDb, 0.5, "scale " + scale);
                tc.verifyLessThanOrEqual(res.RMSErrorDb, res.OrderInfo.rmsErrDb + 1e-6, ...
                    "scale " + scale);
            end
        end
    end

    methods (Test, TestTags = {'robustness'})

        function synthTimeSeriesRefusesUnsortedFrequencies(tc)
            % 2.2.1 took f(1) and f(end) as the band edges and integrated
            % an unsorted grid with trapz: a wrong spectrum and variance.
            [f, S] = lorentzian();
            tc.verifyError(@() timeSeriesPreparation.spectral.synthTimeSeries("psd", ...
                flipud(f), flipud(S), 10, 256), ...
                "timeSeriesPreparation:synthTimeSeries:unsortedFrequencies");
            tc.verifyError(@() timeSeriesPreparation.spectral.synthFromPsd( ...
                flipud(f), flipud(S), 10, 256), ...
                "timeSeriesPreparation:synthTimeSeries:unsortedFrequencies");
        end

        function powerSpectrumFapWithEightSamples(tc)
            % The FAP branch had a test N > 5 that was always true (N >= 8
            % is refused earlier); removing it changes nothing.
            t = [0 0.9 2.1 3 4.2 5 6.1 7]';
            y = sin(2*pi*0.2*t);
            spec = timeSeriesPreparation.spectral.powerSpectrum(t, y, FAP = 0.1);
            tc.verifyEqual(spec.method, 'lomb-scargle');
            tc.verifyNotEmpty(spec.fapLevels);
            tc.verifyTrue(all(isfinite(spec.fapLevels.power)));
            tc.verifyError(@() timeSeriesPreparation.spectral.powerSpectrum(t(1:7), y(1:7), ...
                FAP = 0.1), "timeSeriesPreparation:powerSpectrum:tooFewSamples");
        end

        function arma2acvIsStableAlwaysTrue(tc)
            % A model with a root on or outside the unit circle is refused,
            % so info.IsStable is true for every model that returns.
            [~, ~, info] = timeSeriesPreparation.spectral.arma2acv([1 0.4], [1 -0.999], 5);
            tc.verifyTrue(info.IsStable);
            tc.verifyError(@() timeSeriesPreparation.spectral.arma2acv(1, [1 -1], 5), ...
                "timeSeriesPreparation:arma2acv:nonstationary");
        end
    end
end

% ------------------------------------------------------------------------

function [t, y] = unevenSeries()
% 300 unevenly spaced samples over 100 s with a 0.7 Hz sinusoid.
    s = RandStream("twister", "Seed", 1);
    t = sort(100 * rand(s, 300, 1));
    y = sin(2*pi*0.7*t) + 0.3*randn(s, 300, 1);
end

function [f, S] = lorentzian()
% A Lorentzian PSD on a uniform grid 0..5 Hz (decayed at 5 Hz).
    f = linspace(0, 5, 501)';
    S = 1 ./ (1 + (f/0.2).^2);
end

function o = outputsOf(n, fn)
% The first N outputs of FN, as a cell.
    o = cell(1, n);
    [o{:}] = fn();
end

function s = titleOf(tc, draw)
% Title text of the axes DRAW(ax) draws into, in an invisible figure.
    fig = figure("Visible", "off");
    tc.addTeardown(@close, fig);
    ax = axes("Parent", fig);
    draw(ax);
    s = get(get(ax, "Title"), "String");
end

function y = ciBarsOf(tc, spec, varargin)
% YData of the chi-square bars plotPowerSpectrum draws, in an invisible figure.
    fig = figure("Visible", "off");
    tc.addTeardown(@close, fig);
    ax = axes("Parent", fig);
    h = timeSeriesPreparation.spectral.plotPowerSpectrum(spec, "Axes", ax, varargin{:});
    y = arrayfun(@(b) get(b, "YData"), h.ciBars, "UniformOutput", false);
end
