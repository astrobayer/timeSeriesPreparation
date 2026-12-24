function [share, info] = predictedShare(y, X, group)
%PREDICTEDSHARE  Share of a residual that a linear model predicts for data it has not seen.
%
%   SYNTAX
%     [share, info] = timeSeriesPreparation.predictedShare(y, X, group)
%
%   DESCRIPTION
%     Tests a guess about a deterministic signal: the columns of X are its
%     shape (a shift of the origin along three axes, a bias, a tide's sine
%     and cosine). The model is fitted by least squares to the odd groups
%     (days) and applied to the even ones, and the other way round:
%         share = 1 - sum (y - y_predicted)^2 / sum y^2.
%     A model without content gives share <= 0, however many columns it
%     has, whereas its in-sample share grows with every column. A useless
%     or badly determined model can give a large negative share.
%
%   INPUTS
%     y      (N,1) double   -   The residual; NaN = missing.
%     X      (N,P) double   -   The model's columns; a NaN leaves the row
%                               out.
%     group  (N,1) double   -   Number of the group (e.g. the day); the
%                               groups in ascending order are dealt to the
%                               two halves in turn.
%
%   OUTPUTS
%     share  (1,1) double   -   Out-of-sample share of sum y^2.
%     info   (1,1) struct   -   Fields: inSample (1,1), the share of the
%                               fit to all rows; coefficients (P,1) of
%                               that fit; halves (P,2), those of the odd
%                               and the even groups, whose difference shows
%                               how well they are determined; nRows.
%
%   ACCURACY
%     Least squares by QR on columns scaled to unit norm. The two halves
%     are independent only if the groups are longer than the correlation
%     time of y.
%
%   ERRORS
%     Input:
%       timeSeriesPreparation:predictedShare:sizeMismatch - y, X and group
%           differ in rows, or X has no column.
%       timeSeriesPreparation:predictedShare:tooFewRows - a half has fewer
%           rows than X has columns.
%       timeSeriesPreparation:predictedShare:rankDeficient - the columns of
%           X are linearly dependent in one of the halves.
%
%   EXAMPLE
%     % A bias of 1 in noise of 2: about a fifth of the power.
%     rs = RandStream("twister", "Seed", 8);
%     day = repelem((1:10)', 500);
%     y = 1 + 2 * randn(rs, 5000, 1);
%     share = timeSeriesPreparation.predictedShare(y, ones(5000, 1), day);
%
%   LIMITATIONS
%     Unweighted least squares; no significance. What the residual's own
%     adjustment has absorbed of the signal is missing in y but not in X, so
%     share is a lower bound for a signal that parameters can imitate.
%
%   REFERENCES
%     docs/CONCEPT.md section 7.
%
%   See also timeSeriesPreparation.repeatability, timeSeriesPreparation.crossval, timeSeriesPreparation.regressDrivers.
%
%   ---------------------------------------------------------------------
%   timeSeriesPreparation v4.2.0 | 2026-12-24 12:45 (CET, UTC+01:00) | Matthias Weigelt with the help of Claude (Anthropic) Opus 5.6

    arguments
        y (:,1) double
        X (:,:) double
        group (:,1) double
    end
    [N, P] = size(X);
    if numel(y) ~= N || numel(group) ~= N || P == 0
        error("timeSeriesPreparation:predictedShare:sizeMismatch", ...
            "y, X and group need the same number of rows, and X a column.");
    end
    use = isfinite(y) & isfinite(group) & all(isfinite(X), 2);
    y = y(use);
    X = X(use, :);
    [~, ~, g] = unique(group(use));
    odd = mod(g, 2) == 1;
    if min(nnz(odd), nnz(~odd)) < P
        error("timeSeriesPreparation:predictedShare:tooFewRows", ...
            "%d and %d rows in the halves for %d columns.", nnz(odd), nnz(~odd), P);
    end
    halves = [solve(X(odd, :), y(odd)), solve(X(~odd, :), y(~odd))];
    miss = [y(~odd) - X(~odd, :) * halves(:, 1); y(odd) - X(odd, :) * halves(:, 2)];
    share = 1 - sum(miss.^2) / sum(y.^2);
    all_ = solve(X, y);
    info = struct("inSample", 1 - sum((y - X * all_).^2) / sum(y.^2), ...
        "coefficients", all_, "halves", halves, "nRows", numel(y));
end

% ------------------------------------------------------------------------

function c = solve(X, y)
% Least squares on columns of unit norm; dependent columns are refused.
    scale = vecnorm(X);
    if any(scale == 0) || rank(X ./ scale, 1e-10 * sqrt(size(X, 2))) < size(X, 2)
        error("timeSeriesPreparation:predictedShare:rankDeficient", ...
            "The model's columns are linearly dependent in the rows of one half.");
    end
    c = ((X ./ scale) \ y) ./ scale(:);
end
