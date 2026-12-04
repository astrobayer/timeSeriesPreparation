classdef TestIntegration < matlab.unittest.TestCase
%TESTINTEGRATION  run end to end: a synthetic arc with planted truth, and the classic days' excerpts.
%
%   DESCRIPTION
%     The release-1.0 integration tests of X-10 (owner decisions
%     2026-09-24 and 2026-09-25). The real day against ITSG (V-4, V-17)
%     reads a full day and the ITSG product, whose licence states no
%     redistribution terms, so it runs in TestIntegrationRealData only
%     (tag realdata, started by hand; 2.0.0).
%
%     Synthetic arc: six hours at 1 Hz, three axes, obs = b + s * ref +
%     white noise (1e-10 m/s2), ref two orbital harmonics of 1e-8 m/s2 at
%     10 s; three spikes of 5e-9 m/s2 and a 30 s gap planted. run, given
%     the planted Bias and Scale and noise order [1 0], must mask the
%     spikes (layer qc), report the gap on every axis (fill), find no lag,
%     model the noise at its planted level (sigma2 within 5 %) and leave
%     data from which the fit recovers b and s (tolerances from the noise,
%     sigma_s about 1e-4).
%
%     Classic days (X-13, owner decision 2026-09-27): ACC1B and THR1B of
%     2008-07-02, GRACE A and B (RL02, binary), the committed excerpts of
%     0-3600 s (tests/data/make_excerpts.m; 46 and 81 THR1B records; the
%     full day is TestIntegrationRealData's), through run with QualFlags
%     and Thrusters and no Reference. Units and qualflg meanings come from
%     gracefoReading >= 1.3.0 (JPL D-22027 v1.3 chapter 6). Required:
%     mission GRACE, release 02, m/s2; stages mask and fill, align and qc
%     skipped for want of a reference; layers qualflg_b5-b7 equal to the
%     bits decodeQualFlags gives, meaning "filled data"; a thr layer from
%     at least one firing; weight 0 exactly where a layer removes; epochs
%     and kept observations unchanged.
%
%   COVERAGE
%     reference      - the synthetic arc's planted truth is recovered; the
%                      classic excerpts of A and B run end to end with the
%                      classic presets.
%     contract, precision, robustness, metamorphic, vectorisation, speed -
%                      exempt: TestRun holds run's contract and each
%                      stage's tests the rest.
%
%   ---------------------------------------------------------------------
%   timeSeriesPreparation v2.2.0 | 2026-12-01 12:00 (CET, UTC+01:00) | Matthias Weigelt with the help of Claude Code (Anthropic)

    methods (Test, TestTags = {'reference'})
        function syntheticTruthRecovered(testCase)
            n = 21600;
            b = [2e-7 -1e-7 5e-8];
            s = [0.96 1.02 0.90];
            t = epochs(n, 1e9);
            u = (0:n - 1)' * 2 * pi / 5640;             % orbital argument, 1 Hz
            truth = 1e-8 * [sin(u) + 0.3 * cos(2 * u), cos(u), sin(u + 1) - 0.2 * sin(2 * u)];
            obs = b + s .* truth + 1e-10 * randn(RandStream("twister", "Seed", 11), n, 3);
            spikes = [4000 9001 15003];
            obs(spikes(1), 1) = obs(spikes(1), 1) + 5e-9;
            obs(spikes(2), 2) = obs(spikes(2), 2) - 5e-9;
            obs(spikes(3), 3) = obs(spikes(3), 3) + 5e-9;
            gap = 12001:12030;
            obs(gap, :) = NaN;
            arc = actArc(t, obs, "ACT1B_2020-01-02_C_04.txt", "ACT1B");
            ref = actArc(t(1:10:end), truth(1:10:end, :), "reference.txt", "reference");

            cfg = set(timeSeriesPreparation.Config(arc), "noise", "order", [1 0]);
            res = timeSeriesPreparation.run(arc, Reference = ref, Config = cfg, Bias = b, Scale = s);
            testCase.verifyEqual(res.diagnostics.stages, ["mask" "align" "qc" "noise" "fill"]);
            testCase.verifyEqual(res.flags.alignment, ["aligned" "aligned" "aligned"]);
            testCase.verifyTrue(all(res.arc.layers.qc(spikes)), "Every planted spike is masked.");

            g = res.diagnostics.fill.gaps;
            for m = 1:3
                hit = g.axis == arc.names(m) & g.first == gap(1) & g.last == gap(end);
                testCase.verifyEqual(nnz(hit), 1, "The gap on " + arc.names(m));
            end
            testCase.verifyEqual(res.diagnostics.noise.sigma2, 1e-20 * [1 1 1], "RelTol", 0.05);

            keep = res.arc.weights > 0 & all(isfinite([res.arc.obs res.reference.obs]), 2);
            [sFit, ~, bFit] = fitScale(res.reference.obs(keep, :), res.arc.obs(keep, :));
            testCase.verifyEqual(sFit, s, "AbsTol", 5e-4);
            testCase.verifyEqual(bFit, b, "AbsTol", 5e-12);
        end

        function classicDaysEndToEnd(testCase)
            % X-13: ACC1B and THR1B of 2008-07-02 (classic GRACE, binary,
            % RL02), A and B, through run with QualFlags and Thrusters.
            names = ["lin_accl_x" "lin_accl_y" "lin_accl_z"];
            for sat = ["A" "B"]
                [t, a, aux] = gracefoReading.readL1b(classicFile(testCase, "ACC1B", sat), ...
                    "TimeFormat", "gpsns");
                arc = timeSeriesPreparation.Arc(t, a, aux, Columns = names);
                testCase.verifyEqual([arc.mission arc.release arc.satellite], ["GRACE" "02" sat]);
                testCase.verifyEqual(arc.units, repmat("m/s2", 1, 3), "Units from gracefoReading >= 1.3.0.");
                [tt, ot, at] = gracefoReading.readL1b(classicFile(testCase, "THR1B", sat), ...
                    "TimeFormat", "gpsns");
                thr = timeSeriesPreparation.Arc(tt, ot, at);

                res = timeSeriesPreparation.run(arc, QualFlags = aux, Thrusters = thr);
                testCase.verifyEqual(res.diagnostics.stages, ["mask" "fill"], sat);
                sk = res.diagnostics.skipped;
                testCase.verifyEqual(sk.reason(ismember(sk.stage, ["align" "qc"])), ...
                    ["no Reference"; "no Reference"], sat);

                bits = gracefoReading.decodeQualFlags(aux);
                q = res.diagnostics.mask.qualflg;
                for b = [5 6 7]
                    testCase.verifyEqual(res.arc.layers.("qualflg_b" + b), bits(:, b + 1), sat + " bit " + b);
                    testCase.verifyTrue(contains(q.meaning(b + 1), "filled data"), ...
                        sat + " bit " + b + ": " + q.meaning(b + 1));
                end
                testCase.verifyEqual(q.removes', ismember(0:height(q) - 1, [5 6 7]), sat);
                testCase.verifyGreaterThan(res.diagnostics.mask.thrusters.firings, 0, sat);
                testCase.verifyTrue(any(res.arc.layers.thr), sat);
                testCase.verifyEqual(res.arc.weights == 0, ...
                    any(bits(:, 6:8), 2) | res.arc.layers.thr, sat);

                kept = res.arc.weights > 0;
                testCase.verifyGreaterThan(nnz(kept), 0, sat);
                testCase.verifyEqual(res.arc.t, arc.t, sat);
                testCase.verifyEqual(res.arc.obs(kept, :), arc.obs(kept, :), sat);
                testCase.verifyFalse(any(res.arc.filled), sat + ": fill method ""none"" fills nothing.");
                testCase.log(matlab.unittest.Verbosity.Terse, sprintf( ...
                    "X-13 %s: %d epochs, %d removed (qualflg %d, thr %d; %d firings)", sat, ...
                    numel(t), nnz(~kept), nnz(any(bits(:, 6:8), 2)), nnz(res.arc.layers.thr), ...
                    res.diagnostics.mask.thrusters.firings));
            end
        end
    end
end

% ------------------------------------------------------------------------

function [s, r, b] = fitScale(x, y)
% Per axis, y = b + s * x by least squares, and the correlation of x and y.
    M = size(y, 2);
    s = zeros(1, M); b = zeros(1, M); r = zeros(1, M);
    for m = 1:M
        p = [ones(size(x, 1), 1), x(:, m)] \ y(:, m);
        b(m) = p(1);
        s(m) = p(2);
        c = corrcoef(x(:, m), y(:, m));
        r(m) = c(1, 2);
    end
end

function f = classicFile(testCase, product, sat)
% The committed excerpt of classic PRODUCT of 2008-07-02 for SAT (RL02,
% binary, 0-3600 s), in its day folder below excerpts/ (the pool's layout
% before 2026-12-01).
    f = excerptFile(testCase, "GRACE/L1B/JPL/RL02/2008/2008-07-02/" + product + ...
        "_2008-07-02_" + sat + "_02.dat");
end

function t = epochs(n, stepNs)
% n epochs from 2020-01-02 00:00:18 GPS, stepNs apart.
    t0 = int64(7306 * 86400 - 43200 + 18) * int64(1e9);
    t = t0 + int64(0:n - 1)' * int64(stepNs);
end

function arc = actArc(t, obs, fileName, product)
    c = {'lin_accl_x', 'lin_accl_y', 'lin_accl_z'};
    units = struct('lin_accl_x', 'm/s2', 'lin_accl_y', 'm/s2', 'lin_accl_z', 'm/s2');
    aux = struct("obsNames", {c}, "variableNames", {c}, "variableFieldNames", {c}, ...
        "variableUnits", units, "fileName", fileName, "product", product);
    arc = timeSeriesPreparation.Arc(t, obs, aux);
end
