function out = repeatability(value, coordinates, edges, group, varargin)
%REPEATABILITY  Share of a residual's variance that repeats: the split-half test for deterministic signal.
%
%   SYNTAX
%     out = timeSeriesPreparation.repeatability(value, coordinates, edges, group)
%     out = timeSeriesPreparation.repeatability(value, coordinates, edges, group, MinCount = 5, NNull = 200, Seed = 0)
%
%   DESCRIPTION
%     Noise has no reason to return at the same place; a deterministic
%     signal does. The samples are binned over coordinates in which a
%     suspected signal would be fixed (argument of latitude; latitude,
%     longitude and ascending/descending; beta' ...), once from the odd
%     and once from the even groups (days, revolutions), and the two maps
%     are compared:
%       share       = sum_b n_b m1_b m2_b / sum_b n_b / mean(value^2)
%       correlation = the Pearson correlation of m1 and m2 over the bins
%     over the bins with MinCount samples in both halves, m1_b and m2_b
%     the bin means of the halves, n_b the samples of both. The errors of
%     the two halves are independent if the groups are, so noise of any
%     colour within a group has the expectation share = 0, and a signal
%     fixed in the coordinates enters with its bin-averaged variance.
%     share can be slightly negative for noise.
%     The null distribution: the sign of every group is flipped at random,
%     which destroys what repeats from group to group and keeps the
%     correlation within a group. pValue is the fraction of NNull such
%     flips (and the data themselves) that reach the share found.
%
%   INPUTS
%     value        (N,1) double   -   The residual; NaN = missing.
%     coordinates  (N,K) double   -   One coordinate per column; a NaN
%                                     leaves the sample out.
%     edges        (1,K) cell     -   Bin edges per coordinate, strictly
%                                     increasing vectors (discretize's
%                                     rule; samples outside are left out).
%     group        (N,1) double   -   Number of the group (e.g. the day);
%                                     the groups in ascending order are
%                                     dealt to the two halves in turn.
%
%   OPTIONS
%     MinCount  (1,1) double   [5]     Samples a bin needs in each half.
%     NNull     (1,1) double   [200]   Random flips of the null
%                                      distribution; 0 = none, pValue NaN.
%     Seed      (1,1) double   [0]     Seed of the flips.
%
%   OUTPUTS
%     out  (1,1) struct   -   Fields: share, correlation, pValue,
%                             nullSd (standard deviation of the null
%                             shares), rms (of value), repeatingRms
%                             (sqrt(max(share, 0)) rms, unit of value);
%                             mean, count (the map of all groups, one
%                             dimension per coordinate, mean NaN where
%                             empty); nBins, the bins compared; nGroups.
%
%   ACCURACY
%     Exact accumulation per bin (accumarray). share is unbiased for a
%     signal constant within a bin; what varies inside a bin is averaged
%     and counted as noise, so share is a lower bound of the repeating
%     part. Serial correlation across the border of two groups leaks into
%     share: take groups much longer than the correlation time.
%
%   ERRORS
%     Input:
%       timeSeriesPreparation:repeatability:sizeMismatch - value,
%           coordinates and group differ in rows, or edges in columns.
%       timeSeriesPreparation:repeatability:badEdges - an edge vector has
%           fewer than two entries, is not finite or not increasing.
%       timeSeriesPreparation:repeatability:tooFewGroups - fewer than four
%           groups hold samples.
%       timeSeriesPreparation:repeatability:noBins - fewer than three bins
%           have MinCount samples in both halves.
%
%   EXAMPLE
%     % A 1/rev signal of 1 mm in 5 mm of noise, 20 days.
%     rs = RandStream("twister", "Seed", 3);
%     day = repelem((1:20)', 2880);
%     u = mod((0:numel(day) - 1)' * 1.9, 360);
%     v = 1e-3 * sind(u) + 5e-3 * randn(rs, numel(u), 1);
%     out = timeSeriesPreparation.repeatability(v, u, {0:10:360}, day);
%
%   LIMITATIONS
%     It shows that a signal repeats, not what it is, and it is blind to a
%     deterministic signal that is not fixed in the coordinates given.
%
%   REFERENCES
%     docs/CONCEPT.md section 7.
%
%   See also timeSeriesPreparation.binnedMap, timeSeriesPreparation.predictedShare, timeSeriesPreparation.splitBands.
%
%   ---------------------------------------------------------------------
%   timeSeriesPreparation v4.2.0 | 2026-12-24 12:45 (CET, UTC+01:00) | Matthias Weigelt with the help of Claude (Anthropic) Opus 5.6

    arguments
        value (:,1) double
        coordinates (:,:) double
        edges (1,:) cell
        group (:,1) double
    end
    arguments (Repeating)
        varargin
    end
    options = timeSeriesPreparation.internal.optionsEntry( ...
        "repeatability", string.empty, varargin);
    [N, K] = size(coordinates);
    if numel(value) ~= N || numel(group) ~= N || numel(edges) ~= K || K == 0
        error("timeSeriesPreparation:repeatability:sizeMismatch", ...
            "value, coordinates and group need the same rows, and edges one entry per column.");
    end

    % ---- the bin of every sample -----------------------------------------
    shape = ones(1, max(K, 2));
    bin = ones(N, 1);
    stride = 1;
    use = isfinite(value) & isfinite(group);
    for k = 1:K
        e = edges{k};
        if ~isnumeric(e) || ~isvector(e) || numel(e) < 2 || ~all(isfinite(e)) || any(diff(e) <= 0)
            error("timeSeriesPreparation:repeatability:badEdges", ...
                "Edges must be finite, strictly increasing vectors of at least two entries.");
        end
        i = discretize(coordinates(:, k), e(:).');
        use = use & ~isnan(i);
        shape(k) = numel(e) - 1;
        bin = bin + (i - 1) * stride;
        stride = stride * shape(k);
    end
    v = value(use);
    [~, ~, g] = unique(group(use));
    G = max([g; 0]);
    if G < 4
        error("timeSeriesPreparation:repeatability:tooFewGroups", ...
            "%d group(s) with samples; the two halves need at least two each.", G);
    end

    % ---- sums per bin and group, the maps of the halves ------------------
    S = accumarray([bin(use), g], v, [stride, G], [], 0, true);
    C = accumarray([bin(use), g], 1, [stride, G], [], 0, true);
    odd = mod(1:G, 2) == 1;
    n1 = full(sum(C(:, odd), 2));
    n2 = full(sum(C(:, ~odd), 2));
    good = n1 >= options.MinCount & n2 >= options.MinCount;
    if nnz(good) < 3
        error("timeSeriesPreparation:repeatability:noBins", ...
            "%d bin(s) with %d samples in both halves; at least 3 are needed.", ...
            nnz(good), options.MinCount);
    end
    S1 = S(good, odd);   S2 = S(good, ~odd);
    n1 = n1(good);       n2 = n2(good);
    weight = (n1 + n2) / sum(n1 + n2);
    power = mean(v.^2);
    m1 = full(sum(S1, 2)) ./ n1;
    m2 = full(sum(S2, 2)) ./ n2;
    share = sum(weight .* m1 .* m2) / power;
    r = corrcoef(m1, m2);

    % ---- the null distribution: random signs of the groups ----------------
    pValue = NaN;
    nullSd = NaN;
    if options.NNull > 0
        rs = RandStream("twister", "Seed", options.Seed);
        f1 = 2 * (rand(rs, nnz(odd), options.NNull) > 0.5) - 1;
        f2 = 2 * (rand(rs, nnz(~odd), options.NNull) > 0.5) - 1;
        null = sum(weight .* (S1 * f1 ./ n1) .* (S2 * f2 ./ n2), 1) / power;
        pValue = (1 + nnz(null >= share)) / (options.NNull + 1);
        nullSd = std(null);
    end

    count = full(sum(C, 2));
    mu = full(sum(S, 2)) ./ count;                       % 0 / 0 = NaN: an empty bin
    out = struct("share", share, "correlation", r(1, 2), "pValue", pValue, ...
        "nullSd", nullSd, "rms", sqrt(power), ...
        "repeatingRms", sqrt(max(share, 0) * power), ...
        "mean", reshape(mu, shape), "count", reshape(count, shape), ...
        "nBins", nnz(good), "nGroups", G);
end
