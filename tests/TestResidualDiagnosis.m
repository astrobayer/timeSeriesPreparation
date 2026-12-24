classdef TestResidualDiagnosis < matlab.unittest.TestCase
%TESTRESIDUALDIAGNOSIS  repeatability, predictedShare, crossCorrelation and splitBands.
%
%   DESCRIPTION
%     The four functions that ask whether a residual is noise. Planted
%     signals of known variance in noise of known colour; the references
%     are the closed-form variances (a sine of amplitude A has A^2 / 2) and
%     explicit loops. The bounds on random quantities are several standard
%     deviations of the scatter over the seeds, stated at each test. The
%     refusals are fired by their own triggers.
%
%   COVERAGE
%     reference      - the planted share, the maps against loops, the bands'
%                      RMS of two sines, lags against a loop.
%     contract       - shapes, NaN handling, empty bins, options off.
%     metamorphic    - scaling a series, swapping the halves, adding bands,
%                      swapping the series of a correlation.
%     robustness     - every identifier fires.
%     precision, vectorisation, speed - exempt: exact sums, one QR or FFT.
%
%   ---------------------------------------------------------------------
%   timeSeriesPreparation v4.2.0 | 2026-12-24 12:55 (CET, UTC+01:00) | Matthias Weigelt with the help of Claude (Anthropic) Opus 5.6

    methods (Test, TestTags = {'reference'})
        function repeatingSignalInColouredNoise(testCase)
            % 1 mm sine over u (variance 0.5) in AR(0.9) noise of variance 4, 40 days: the
            % expected share is 0.5 / 4.5; its scatter over the seeds is about 0.01.
            [v, u, day] = signalAndNoise(1, 1);
            out = timeSeriesPreparation.repeatability(v, u, {0:10:360}, day);
            testCase.verifyEqual(out.share, 0.5 / 4.5, "AbsTol", 0.05);
            testCase.verifyEqual(out.repeatingRms, sqrt(0.5), "RelTol", 0.25);
            testCase.verifyGreaterThan(out.correlation, 0.9);
            testCase.verifyLessThan(out.pValue, 0.01);
            testCase.verifyEqual(out.nGroups, 40);
            testCase.verifyEqual(out.nBins, 36);
        end

        function noiseDoesNotRepeat(testCase)
            % the same noise without the sine: share 0 within five of its null's sigmas
            [v, u, day] = signalAndNoise(0, 2);
            out = timeSeriesPreparation.repeatability(v, u, {0:10:360}, day);
            testCase.verifyLessThan(abs(out.share), 5 * out.nullSd);
            testCase.verifyGreaterThan(out.pValue, 0.001);
            testCase.verifyLessThan(out.nullSd, 0.02);
        end

        function shareEqualsTheExplicitLoop(testCase)
            % two coordinates, every quantity by loops over the bins
            rs = RandStream("twister", "Seed", 4);
            c = rand(rs, 4000, 2);
            day = repelem((1:8)', 500);
            v = c(:, 1) + randn(rs, 4000, 1);
            e = {0:0.25:1, 0:0.5:1};
            out = timeSeriesPreparation.repeatability(v, c, e, day, NNull = 0);
            [p, n] = deal(0);
            for i = 1:4
                for j = 1:2
                    in = c(:, 1) >= e{1}(i) & c(:, 1) < e{1}(i + 1) & c(:, 2) >= e{2}(j) & c(:, 2) < e{2}(j + 1);
                    h = mod(day, 2) == 1;
                    p = p + nnz(in) * mean(v(in & h)) * mean(v(in & ~h));
                    n = n + nnz(in);
                    testCase.verifyEqual(out.mean(i, j), mean(v(in)), "AbsTol", 1e-12);
                    testCase.verifyEqual(out.count(i, j), nnz(in));
                end
            end
            testCase.verifyEqual(out.share, p / n / mean(v.^2), "AbsTol", 1e-12);
            testCase.verifyTrue(isnan(out.pValue));
        end

        function predictionOfABias(testCase)
            % bias 1, noise 2: share 1 / 5 out of sample; the scatter is about 0.01
            rs = RandStream("twister", "Seed", 8);
            day = repelem((1:10)', 500);
            y = 1 + 2 * randn(rs, 5000, 1);
            [share, info] = timeSeriesPreparation.predictedShare(y, ones(5000, 1), day);
            testCase.verifyEqual(share, 0.2, "AbsTol", 0.05);
            testCase.verifyEqual(info.coefficients, mean(y), "AbsTol", 1e-12);
            testCase.verifyEqual(info.halves(1), mean(y(mod(day, 2) == 1)), "AbsTol", 1e-12);
        end

        function uselessModelPredictsNothing(testCase)
            % 40 random columns: the fit gains, the prediction loses
            rs = RandStream("twister", "Seed", 9);
            day = repelem((1:10)', 100);
            [share, info] = timeSeriesPreparation.predictedShare(randn(rs, 1000, 1), ...
                randn(rs, 1000, 40), day);
            testCase.verifyLessThan(share, 0);
            testCase.verifyGreaterThan(info.inSample, 0);
        end

        function correlationFindsTheLag(testCase)
            [t, x] = colouredSeries(3000, 5);
            out = timeSeriesPreparation.crossCorrelation(t, x, t + 60, x, -120:30:120);
            testCase.verifyEqual(out.lagMax, 60);
            testCase.verifyEqual(out.rMax, 1, "AbsTol", 1e-12);
            testCase.verifyEqual(out.n(out.lags == 60), 3000);
            y = x + 0.5 * flipud(x);
            out = timeSeriesPreparation.crossCorrelation(t, x, t, y, 90);
            c = corrcoef(x(1:end - 3), y(4:end));
            testCase.verifyEqual(out.r, c(1, 2), "AbsTol", 1e-12);
        end

        function bandsOfTwoSines(testCase)
            % 3 and 7 mHz, both periodic in the span: each in its band, A / sqrt(2)
            t = (0:9999).' * 10;
            v = 5 + 2 * sin(2 * pi * 3e-3 * t) + 4 * cos(2 * pi * 7e-3 * t);
            [s, r, b] = timeSeriesPreparation.splitBands(v, 10, [0 5 10 60] * 1e-3);
            testCase.verifyEqual(r, [2, 4, 0] / sqrt(2), "AbsTol", 1e-10);
            testCase.verifyEqual(s(:, 1), 2 * sin(2 * pi * 3e-3 * t), "AbsTol", 1e-10);
            testCase.verifyEqual(b, [0 5; 5 10; 10 60] * 1e-3, "AbsTol", 1e-15);
        end
    end

    methods (Test, TestTags = {'contract'})
        function missingSamplesAndEmptyBins(testCase)
            [v, u, day] = signalAndNoise(1, 3);
            clean = timeSeriesPreparation.repeatability(v, u, {0:30:360}, day, NNull = 0);
            pad = @(x, a) [x; a * ones(100, 1)];
            out = timeSeriesPreparation.repeatability(pad(v, NaN), pad(u, 5), ...
                {0:30:360}, pad(day, 1), NNull = 0);
            testCase.verifyEqual(out, clean);
            wide = timeSeriesPreparation.repeatability(v, u, {[0:30:360 400]}, day, NNull = 0);
            testCase.verifySize(wide.mean, [13 1]);
            testCase.verifyTrue(isnan(wide.mean(13)));
            testCase.verifyEqual(wide.share, clean.share, "AbsTol", 1e-14);
        end

        function correlationWithGapsAndTooFewPairs(testCase)
            [t, x] = colouredSeries(200, 7);
            y = x;
            y(1:50) = NaN;
            out = timeSeriesPreparation.crossCorrelation(t, x, t, y, [0 5910 1e9]);
            testCase.verifyEqual(out.n, [150 3 0]);
            testCase.verifyTrue(all(isnan(out.r(2:3))));
            none = timeSeriesPreparation.crossCorrelation(t, x, t, y, 1e9);
            testCase.verifyTrue(isnan(none.rMax) && isnan(none.lagMax));
            shifted = timeSeriesPreparation.crossCorrelation(t, x, t + 0.4, x, 0, Tolerance = 0.5);
            testCase.verifyEqual(shifted.n, 200);
        end
    end

    methods (Test, TestTags = {'metamorphic'})
        function scalesAndSymmetries(testCase)
            [v, u, day] = signalAndNoise(1, 6);
            a = timeSeriesPreparation.repeatability(v, u, {0:20:360}, day);
            b = timeSeriesPreparation.repeatability(-1e-3 * v, u, {0:20:360}, day + 1);
            testCase.verifyEqual(b.share, a.share, "RelTol", 1e-10);
            testCase.verifyEqual(b.repeatingRms, 1e-3 * a.repeatingRms, "RelTol", 1e-10);
            [s, r] = timeSeriesPreparation.splitBands(v(1:4001), 30, [0 1 4 20] * 1e-3);
            testCase.verifyEqual(sum(s, 2), v(1:4001) - mean(v(1:4001)), "AbsTol", 1e-12);
            testCase.verifyEqual(sum(r.^2), var(v(1:4001), 1), "RelTol", 1e-12);
            [t, x] = colouredSeries(500, 10);
            y = filter([0 0 1], 1, x) + 0.1 * flipud(x);
            xy = timeSeriesPreparation.crossCorrelation(t, x, t, y, -90:30:90);
            yx = timeSeriesPreparation.crossCorrelation(t, y, t, x, 90:-30:-90);
            testCase.verifyEqual(yx.r, xy.r, "AbsTol", 1e-12);
            X = [ones(size(v)), sind(u)];
            testCase.verifyEqual(timeSeriesPreparation.predictedShare(v, X .* [1e-6 1e6], day), ...
                timeSeriesPreparation.predictedShare(v, X, day), "RelTol", 1e-8);
        end
    end

    methods (Test, TestTags = {'robustness'})
        function refusals(testCase)
            p = "timeSeriesPreparation:";
            v = randn(RandStream("twister", "Seed", 1), 100, 1);
            u = linspace(0, 1, 100).';
            g = repelem((1:4).', 25);
            rep = @timeSeriesPreparation.repeatability;
            testCase.verifyError(@() rep(v, u(1:99), {0:1}, g), p + "repeatability:sizeMismatch");
            testCase.verifyError(@() rep(v, u, {0:1, 0:1}, g), p + "repeatability:sizeMismatch");
            testCase.verifyError(@() rep(v, u, {[0 0 1]}, g), p + "repeatability:badEdges");
            testCase.verifyError(@() rep(v, u, {0:0.5:1}, min(g, 3)), p + "repeatability:tooFewGroups");
            testCase.verifyError(@() rep(v, u, {0:0.5:1}, g), p + "repeatability:noBins");
            pre = @timeSeriesPreparation.predictedShare;
            testCase.verifyError(@() pre(v, u(1:9), g), p + "predictedShare:sizeMismatch");
            testCase.verifyError(@() pre(v, zeros(100, 0), g), p + "predictedShare:sizeMismatch");
            testCase.verifyError(@() pre(v(1:4), eye(4), g(1:4)), p + "predictedShare:tooFewRows");
            testCase.verifyError(@() pre(v, [u u], g), p + "predictedShare:rankDeficient");
            cor = @timeSeriesPreparation.crossCorrelation;
            testCase.verifyError(@() cor(u, v(1:9), u, v, 0), p + "crossCorrelation:sizeMismatch");
            testCase.verifyError(@() cor(flipud(u), v, u, v, 0), p + "crossCorrelation:notIncreasing");
            split = @timeSeriesPreparation.splitBands;
            testCase.verifyError(@() split([v; NaN], 1, [0 1]), p + "splitBands:notFinite");
            testCase.verifyError(@() split(v, 1, [0.2 0.1]), p + "splitBands:badEdges");
            testCase.verifyError(@() split(v, 1, 0.1), p + "splitBands:badEdges");
        end
    end
end

% -------------------------------------------------------------------------

function [v, u, day] = signalAndNoise(amplitude, seed)
% 40 days of 30 s samples: a sine over u (deg, 95 min period) of the amplitude, and AR(0.9)
% noise of variance 4.
rs = RandStream("twister", "Seed", seed);
n = 40 * 2880;
day = repelem((1:40).', 2880);
u = mod((0:n - 1).' * 360 / 189.5, 360);
e = 2 * sqrt(1 - 0.81) * randn(rs, n, 1);
v = amplitude * sind(u) + filter(1, [1 -0.9], e);
end

function [t, x] = colouredSeries(n, seed)
% n samples of AR(0.9) noise at 30 s.
t = (0:n - 1).' * 30;
x = filter(1, [1 -0.9], randn(RandStream("twister", "Seed", seed), n, 1));
end
