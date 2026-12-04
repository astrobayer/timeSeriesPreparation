function [arc, ref, cfg, truth, b, s] = reviewSyntheticDay(n)
%REVIEWSYNTHETICDAY  Review harness: an ACT1B-like synthetic arc of n 1-Hz epochs with planted truth.
%   The setting of TestIntegration/syntheticTruthRecovered (bias b, scale s,
%   1e-10 white noise, three spikes, one 30-sample gap, reference at 0.1 Hz),
%   for any n >= 16000. Not product code.
    b = [2e-7 -1e-7 5e-8];
    s = [0.96 1.02 0.90];
    t0 = int64(7306 * 86400 - 43200 + 18) * int64(1e9);
    t = t0 + int64(0:n - 1)' * int64(1e9);
    u = (0:n - 1)' * 2 * pi / 5640;
    truth = 1e-8 * [sin(u) + 0.3 * cos(2 * u), cos(u), sin(u + 1) - 0.2 * sin(2 * u)];
    obs = b + s .* truth + 1e-10 * randn(RandStream("twister", "Seed", 11), n, 3);
    spikes = [4000 9001 15003];
    obs(spikes(1), 1) = obs(spikes(1), 1) + 5e-9;
    obs(spikes(2), 2) = obs(spikes(2), 2) - 5e-9;
    obs(spikes(3), 3) = obs(spikes(3), 3) + 5e-9;
    obs(12001:12030, :) = NaN;
    arc = actArc(t, obs, "ACT1B_2020-01-02_C_04.txt", "ACT1B");
    ref = actArc(t(1:10:end), truth(1:10:end, :), "reference.txt", "reference");
    cfg = set(timeSeriesPreparation.Config(arc), "noise", "order", [1 0]);
end

function arc = actArc(t, obs, fileName, product)
    c = {'lin_accl_x', 'lin_accl_y', 'lin_accl_z'};
    units = struct('lin_accl_x', 'm/s2', 'lin_accl_y', 'm/s2', 'lin_accl_z', 'm/s2');
    aux = struct("obsNames", {c}, "variableNames", {c}, "variableFieldNames", {c}, ...
        "variableUnits", units, "fileName", fileName, "product", product);
    arc = timeSeriesPreparation.Arc(t, obs, aux);
end
