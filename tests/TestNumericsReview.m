classdef TestNumericsReview < matlab.unittest.TestCase
%TESTNUMERICSREVIEW  Regression tests for the findings of the numerics review of 2.1.0.
%
%   DESCRIPTION
%     The numerics review of release 2.1.0 (2026-12-04) backed each finding
%     with a probe. The probes of the defects that 2.1.1 fixes are kept
%     here as regression tests, each named after its finding and checked
%     against an oracle independent of the code: a closed form, a hand
%     computation, an exhaustive search or statsmodels 0.15. Findings whose
%     natural home is an existing suite are tested there (arma2acvTest,
%     synthTimeSeriesTest and others); this class holds the rest.
%
%   COVERAGE
%     reference   - N-003: the exact MLE of an invertible MA(2) outside
%                   the region the old MA map could reach (tsFitArima and
%                   tsFitSarima) against statsmodels; N-004: detectJumps
%                   equals the exhaustive optimum under MinSegment (two
%                   hand cases, 200 random cases).
%
%   ---------------------------------------------------------------------
%   timeSeriesPreparation v2.1.0 | 2026-12-04 12:00 (CET, UTC+01:00) | Matthias Weigelt with the help of Claude Code (Anthropic)

    methods (Test, TestTags = {'reference'})

        function n003MaRegionArima(tc)
            % theta = [1.0 0.5] is invertible (roots of 1 + z + 0.5 z^2 have
            % modulus sqrt(2)) but has theta1 + theta2 > 1, outside the
            % region the unflipped PACF map reached. Oracle: statsmodels
            % 0.15 SARIMAX(order=(0,0,2), trend='n') exact MLE on the same
            % series: llf -1430.7852174539207, theta [0.98125 0.50792].
            % The old code stopped at -1470.28.
            y = ma2Series();
            m = timeSeriesPreparation.tsmodels.tsFitArima(y, 0, 0, 2, Constant = false);
            tc.verifyGreaterThan(m.logL, -1430.7852174539207 - 1e-3);
            tc.verifyEqual(m.ma, [0.9812502520706003 0.5079208442723426], 'AbsTol', 1e-3);
        end

        function n003MaRegionSarima(tc)
            % The same series and oracle through tsFitSarima's exact path.
            y = ma2Series();
            m = timeSeriesPreparation.tsmodels.tsFitSarima(y, [0 0 2], [0 0 0], 1, ...
                Method = "exact", Constant = false);
            tc.verifyGreaterThan(m.logL, -1430.7852174539207 - 1e-3);
            tc.verifyEqual(m.ma, [0.9812502520706003 0.5079208442723426], 'AbsTol', 2e-3);
        end

        function n004PeltMinSegment2(tc)
            % Hand oracle: x = [1 -1 -2 2 -2 3 2 -3], beta = 4,
            % MinSegment = 2. No change point: RSS about the mean 0 is 36.
            % Immediate pruning dropped tau = 0 at t = 7 and returned a
            % change at 6 with objective 37.867.
            x = [1 -1 -2 2 -2 3 2 -3]';
            [~, info] = timeSeriesPreparation.qc.detectJumps(x, Epoch = epochs(numel(x)), ...
                Penalty = 4, MinSegment = 2);
            tc.verifyEqual(info.cost, 36, 'AbsTol', 1e-12);
            tc.verifyEmpty(info.changePoints{1});
        end

        function n004PeltMinSegment3(tc)
            % Hand oracle: x = [0 -1 -3 0 -1 1 -3], beta = 1, MinSegment 3:
            % one segment, mean -1, RSS 14 (old code: 14.4167).
            x = [0 -1 -3 0 -1 1 -3]';
            [~, info] = timeSeriesPreparation.qc.detectJumps(x, Epoch = epochs(numel(x)), ...
                Penalty = 1, MinSegment = 3);
            tc.verifyEqual(info.cost, 14, 'AbsTol', 1e-12);
            tc.verifyEmpty(info.changePoints{1});
        end

        function n004PeltRandomExhaustive(tc)
            % 200 random series, n 8..40, MinSegment 2..6: the objective
            % equals the exhaustive optimal partitioning (no pruning) to
            % 1e-9 relative. About 9 % of these cases failed before.
            s = RandStream('mt19937ar', 'Seed', 4);
            betas = [0.5 1 2 4 8];
            nBad = 0;
            for k = 1:200
                n = randi(s, [8 40]); m = randi(s, [2 6]);
                if n < 2 * m, continue; end
                x = randi(s, [-3 3], n, 1) + rand(s) * randn(s, n, 1);
                beta = betas(randi(s, numel(betas)));
                [~, info] = timeSeriesPreparation.qc.detectJumps(x, Epoch = epochs(n), ...
                    Penalty = beta, MinSegment = m);
                Fex = exhaustiveLevel(x, beta, m);
                if abs(info.cost - Fex) > 1e-9 * max(1, abs(Fex)), nBad = nBad + 1; end
            end
            tc.verifyEqual(nBad, 0);
        end
    end
end

% ------------------------------------------------------------------------

function y = ma2Series()
% 1000 samples of an MA(2), theta = [1.0 0.5], driven by lcg(1002, 777).
    e = lcg(1002, 777);
    y = e(3:end) + 1.0*e(2:end-1) + 0.5*e(1:end-2);
end

function u = lcg(n, seed)
% Park-Miller minimal standard LCG, exact in double, mapped to zero mean and
% unit variance; reproduced bit for bit in Python for the oracle.
    a = 16807; m = 2147483647; s = seed; u = zeros(n, 1);
    for t = 1:n
        s = mod(a*s, m); u(t) = s;
    end
    u = (u/m - 0.5)*sqrt(12);
end

function t = epochs(K)
% K epochs at 1 Hz, UTC.
    t = datetime(2020, 1, 1, 'TimeZone', 'UTC') + seconds((0:K - 1)');
end

function F = exhaustiveLevel(x, beta, m)
% Exhaustive optimal partitioning of sum RSS + beta * (change points),
% segments of at least m samples, RSS about the segment mean.
    n = numel(x);
    Fv = inf(n + 1, 1); Fv(1) = -beta;
    for t = m:n
        best = inf;
        for tau = 0:t - m
            if isinf(Fv(tau + 1)), continue; end
            seg = x(tau + 1:t);
            v = Fv(tau + 1) + sum((seg - mean(seg)).^2) + beta;
            if v < best, best = v; end
        end
        Fv(t + 1) = best;
    end
    F = Fv(n + 1);
end
