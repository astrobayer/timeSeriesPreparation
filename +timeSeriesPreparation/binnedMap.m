function map = binnedMap(value, a, b, varargin)
%BINNEDMAP  Mean, standard deviation and count of a value in bins of two coordinates.
%
%   SYNTAX
%     map = timeSeriesPreparation.binnedMap(value, a, b, edgesA, edgesB)
%     map = timeSeriesPreparation.binnedMap(value, a, b, EdgesA = edgesA, EdgesB = edgesB)
%
%   DESCRIPTION
%     The binned map of CONCEPT 7, e.g. a residual over (beta', u). Each
%     sample falls in the bin of its a and b by discretize's rule: bins
%     are [e_i, e_(i+1)), the last one closed [e_(n-1), e_n]. Samples with
%     NaN in value, a or b, samples with Inf in value, and samples outside
%     the edges (an infinite a or b among them), are ignored and not
%     counted in nUsed.
%     Per bin: the mean, the standard deviation (normalised by n - 1; NaN
%     below two samples) and the count. Empty bins have mean NaN (owner
%     decision 2026-09-24). The edges are the caller's: a bin width is
%     physics, not a default (R5). The edges are given either as the
%     fourth and fifth arguments or as the options EdgesA and EdgesB; the
%     name-value form cannot swap them with a and b.
%
%   INPUTS
%     value   (N,1) double   -   The mapped quantity, e.g. a residual.
%     a       (N,1) double   -   First coordinate, e.g. beta' in deg.
%     b       (N,1) double   -   Second coordinate, e.g. u in deg.
%     edgesA  (1,:) double   -   Bin edges of a, strictly increasing,
%                                at least two; optional when EdgesA is
%                                given.
%     edgesB  (1,:) double   -   Bin edges of b, likewise; optional when
%                                EdgesB is given.
%
%   OPTIONS
%     EdgesA  (1,:) double   []   Bin edges of a, the name-value form of
%                                 edgesA. One of the two is required.
%     EdgesB  (1,:) double   []   Bin edges of b, the name-value form of
%                                 edgesB. One of the two is required.
%
%   OUTPUTS
%     map  (1,1) struct   -   Fields: mean, sd, count (numel(edgesA) - 1,
%                             numel(edgesB) - 1), rows along a; edgesA,
%                             edgesB; centresA, centresB (bin midpoints);
%                             nUsed, the samples inside the edges.
%
%   ACCURACY
%     Exact accumulation per bin (accumarray); TestBinnedMap holds it
%     against an explicit loop over the bins to 1e-12.
%
%   ERRORS
%     Input:
%       timeSeriesPreparation:binnedMap:sizeMismatch - value, a and b are
%           not vectors of one length.
%       timeSeriesPreparation:binnedMap:badEdges - an edge vector has
%           fewer than two entries, is not strictly increasing, or is not
%           finite.
%       timeSeriesPreparation:binnedMap:edgesMissing - the edges of a or b
%           are given neither positionally nor as EdgesA/EdgesB (or are
%           empty).
%       timeSeriesPreparation:binnedMap:aliasConflict - edgesA and EdgesA,
%           or edgesB and EdgesB, are both given and differ.
%
%   EXAMPLE
%     % A residual over beta' and u in 10 x 30 degree bins.
%     rs = RandStream("twister", "Seed", 23);
%     beta = 180 * rand(rs, 5000, 1) - 90;
%     u = 360 * rand(rs, 5000, 1);
%     r = 1e-9 * sind(u) .* cosd(beta) + 1e-10 * randn(rs, 5000, 1);
%     map = timeSeriesPreparation.binnedMap(r, beta, u, EdgesA = -90:10:90, EdgesB = 0:30:360);
%
%   LIMITATIONS
%     No wrap-around: an angle such as u must be mapped into the edges'
%     range by the caller (u = 360 falls in the last bin, 0 in the first).
%     No weighting and no robust statistics.
%
%     Changed in 2.3.0: the edges may be given as EdgesA and EdgesB.
%
%   REFERENCES
%     docs/CONCEPT.md section 7.
%
%   See also timeSeriesPreparation.drivers, timeSeriesPreparation.regressDrivers, discretize, accumarray.
%
%   ---------------------------------------------------------------------
%   timeSeriesPreparation v4.1.0 | 2026-12-05 14:00 (CET, UTC+01:00) | Matthias Weigelt with the help of Claude Code (Anthropic)

    arguments
        value double
        a double
        b double
    end
    arguments (Repeating)
        varargin
    end
    [options, ~, leading] = timeSeriesPreparation.internal.optionsEntry( ...
        "binnedMap", string.empty, varargin, 2);
    [edgesA, edgesB] = leadingArguments(leading{:});
    edgesA = resolveEdges(edgesA, options.EdgesA, "a");
    edgesB = resolveEdges(edgesB, options.EdgesB, "b");
    if ~isvector(value) || ~isequal(numel(a), numel(value)) ...
            || ~isequal(numel(b), numel(value)) || ~isvector(a) || ~isvector(b)
        error("timeSeriesPreparation:binnedMap:sizeMismatch", ...
            "value, a and b must be vectors of one length.");
    end
    checkEdges(edgesA);
    checkEdges(edgesB);
    ia = discretize(a(:), edgesA);
    ib = discretize(b(:), edgesB);
    v = value(:);
    use = ~isnan(ia) & ~isnan(ib) & isfinite(v);    % NaN and Inf values ignored
    shape = [numel(edgesA) - 1, numel(edgesB) - 1];
    subs = [ia(use), ib(use)];
    count = accumarray(subs, 1, shape);
    total = accumarray(subs, v(use), shape);
    mu = total ./ count;
    mu(count == 0) = NaN;
    dev = v(use) - mu(sub2ind(shape, ia(use), ib(use)));
    sd = sqrt(accumarray(subs, dev.^2, shape) ./ (count - 1));
    sd(count < 2) = NaN;
    centresA = (edgesA(1:end-1) + edgesA(2:end)) / 2;
    centresB = (edgesB(1:end-1) + edgesB(2:end)) / 2;
    map = struct("mean", mu, "sd", sd, "count", count, ...
        "edgesA", edgesA(:)', "edgesB", edgesB(:)', ...
        "centresA", centresA(:)', "centresB", centresB(:)', ...
        "nUsed", nnz(use));
end

% ------------------------------------------------------------------------

function edges = resolveEdges(positional, nameValue, coordinate)
% The edges of coordinate "a" or "b", from the positional or the
% name-value form.
    if isempty(positional) && isempty(nameValue)
        error("timeSeriesPreparation:binnedMap:edgesMissing", ...
            "The bin edges of %s are missing: give them as edges%s or as " + ...
            "Edges%s = ...; they have no default (R5).", coordinate, ...
            upper(coordinate), upper(coordinate));
    end
    if ~isempty(positional) && ~isempty(nameValue) && ~isequal(positional, nameValue)
        error("timeSeriesPreparation:binnedMap:aliasConflict", ...
            "edges%s and Edges%s differ; give one of them.", upper(coordinate), upper(coordinate));
    end
    edges = positional;
    if isempty(edges)
        edges = nameValue;
    end
end

function checkEdges(e)
% At least two finite, strictly increasing edges in a vector.
    if ~isvector(e) || numel(e) < 2 || ~all(isfinite(e)) || any(diff(e) <= 0)
        error("timeSeriesPreparation:binnedMap:badEdges", ...
            "Edges must be a finite, strictly increasing vector of at least two entries.");
    end
end

function [edgesA, edgesB] = leadingArguments(edgesA, edgesB)
% The optional positional arguments, as the arguments block declared them.
arguments
    edgesA double = []
    edgesB double = []
end
end
