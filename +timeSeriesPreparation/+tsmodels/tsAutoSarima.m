function [best, tbl] = tsAutoSarima(x, maxOrder, maxSeasonal, s, varargin)
%TSAUTOSARIMA  Grid search over seasonal ARIMA orders minimising AIC or BIC.
%
%   SYNTAX
%     [best, tbl] = timeSeriesPreparation.tsmodels.tsAutoSarima(x, maxOrder, maxSeasonal, s)
%     [best, tbl] = timeSeriesPreparation.tsmodels.tsAutoSarima(x, [2 1 2], [1 1 1], 12, Criterion = "bic")
%     best = timeSeriesPreparation.tsmodels.tsAutoSarima(x, [1 0 0], [1 0 0], 6, Method = "exact", Constant = false)
%
%   DESCRIPTION
%     Chooses the orders of a multiplicative SARIMA(p,d,q)(P,D,Q)_s model
%     when they are not known. Every model of the rectangular grid
%     0 <= p <= maxp, ..., 0 <= Q <= maxQ except the all-zero one is fitted
%     with tsFitSarima; a fit that fails (too short, not estimable) or has a
%     non-finite criterion is skipped. best is the fit with the smallest
%     criterion, tbl lists all successful fits sorted by it (ties keep the
%     grid order: p outermost, then d, q, P, D, Q innermost). Here maxp,
%     maxd, maxq bound the non-seasonal orders and maxP, maxD, maxQ the
%     seasonal ones (tsAutoArima's maxAR, maxMA are non-seasonal).
%
%     The differencing orders d and D are searched too. With Method "css"
%     (the default) every candidate is conditioned (tsFitSarima's
%     NCondition) so that its residuals cover the same samples
%     x(c+1:end), c = maxd + s maxD + max(maxp + s maxP, maxq + s maxQ),
%     and the criteria compare. With "exact" each fit's own AIC/BIC, on
%     its own nObs, is used; fix d and D there for a clean comparison.
%     Every option other than Criterion is passed to each tsFitSarima call
%     only when given, so tsFitSarima's own defaults (listed under
%     OPTIONS) apply otherwise. Base MATLAB only.
%
%   INPUTS
%     x            (:,1) double   -   Series; finite, or NaN gaps with
%                                     Method = "exact" and d = D = 0.
%     maxOrder     (1,3) double   -   Upper non-seasonal orders [maxp maxd
%                                     maxq], each a nonnegative integer;
%                                     []: [2 1 2].
%     maxSeasonal  (1,3) double   -   Upper seasonal orders [maxP maxD
%                                     maxQ] (operators in B^s); []:
%                                     [1 1 1].
%     s            (1,1) double   -   Seasonal period in samples, an
%                                     integer >= 2.
%
%   OPTIONS
%     Criterion  (1,1) string    ["aic"]   Selection criterion, "aic" or
%                                          "bic" (case-insensitive).
%     Method     (1,1) string    ["css"]   Passed to tsFitSarima: "css" or
%                                          "exact".
%     Constant   (1,1) logical   [true]    Passed to tsFitSarima: fit a
%                                          mean.
%     Display    (1,1) string    ["off"]   Passed to tsFitSarima: fminsearch
%                                          display.
%     MaxIter    (1,1) double    [3000]    Passed to tsFitSarima: iteration
%                                          cap per start.
%     NStart     (1,1) double    [3]       Passed to tsFitSarima: number of
%                                          optimiser starts.
%
%   OUTPUTS
%     best  (1,1) struct   -   The best fit, a tsFitSarima struct.
%     tbl   (R,9) double   -   One row per successful fit, [p d q P D Q
%                              criterion aic bic], sorted ascending by the
%                              criterion (column 7). Unlike tsAutoArima's
%                              (R,6) candidates it has no logL column
%                              (v1.3.1 layout, kept).
%
%   ACCURACY
%     That of tsFitSarima for each fit; the search itself is exhaustive over
%     the grid. The exact-ML SARIMA likelihood reproduces the direct
%     multivariate-normal density to about 1e-14 (sigtools v1.3.1 HANDOFF,
%     section 3). Unchanged from sigtools v1.3.1; TestSigtoolsEquivalence (to 3.0.1)
%     held it bit for bit.
%
%   ERRORS
%     Options:
%       timeSeriesPreparation:tsAutoSarima:criterion - Criterion is neither
%           "aic" nor "bic" (tsAutoArima raises :badOption for the same
%           cause; both identifiers are kept for callers that catch them).
%     Fit:
%       timeSeriesPreparation:tsAutoSarima:noFit - no order in the grid
%           could be fitted.
%     Input:
%       A maxOrder or maxSeasonal that is not three nonnegative integers,
%       an s that is not an integer >= 2, or an unknown option, is refused
%       by the arguments block or by validateattributes with a MATLAB:
%       identifier.
%
%   EXAMPLE
%     % A seasonal AR(1) with period 4 on a small grid.
%     x = filter(1, [1 0 0 0 -0.6], randn(RandStream("twister", "Seed", 5), 300, 1));
%     [best, tbl] = timeSeriesPreparation.tsmodels.tsAutoSarima(x, [1 0 0], [1 0 0], 4, Criterion = "bic");
%
%   LIMITATIONS
%     The cost grows with the product of the grid sizes, each fit with
%     NStart optimiser starts. AIC/BIC across different d and D are not
%     strictly comparable (see above). Only the tsFitSarima options listed
%     above are forwarded.
%
%   REFERENCES
%     G. E. P. Box, G. M. Jenkins, G. C. Reinsel, Time Series Analysis:
%     Forecasting and Control, Wiley. sigtools v1.3.1 HANDOFF (the archive, in docs/dev/inputs to 3.0.1),
%     sections 3 and 6.
%
%   See also timeSeriesPreparation.tsmodels.tsFitSarima, timeSeriesPreparation.tsmodels.tsAutoArima, timeSeriesPreparation.tsmodels.tsForecast, timeSeriesPreparation.tsmodels.tsModelDisp.
%
%   ---------------------------------------------------------------------
%   timeSeriesPreparation v4.0.0 | 2026-12-05 14:00 (CET, UTC+01:00) | Matthias Weigelt with the help of Claude Code (Anthropic)

    arguments
        x {mustBeNumeric, mustBeReal}
        maxOrder {mustBeNumeric}
        maxSeasonal {mustBeNumeric}
        s (1,1) {mustBeNumeric, mustBeInteger, mustBeGreaterThanOrEqual(s, 2)}
        % Forwarded to tsFitSarima only when given, so that its own
        % defaults apply otherwise.
    end
    arguments (Repeating)
        varargin
    end
    [options, dataPairs] = timeSeriesPreparation.internal.optionsEntry( ...
        "tsAutoSarima", ["Criterion" "Method" "Constant" "Display" "MaxIter" "NStart"], varargin);
    data = dataArguments(dataPairs{:});
    if isempty(maxOrder),    maxOrder    = [2 1 2]; end
    if isempty(maxSeasonal), maxSeasonal = [1 1 1]; end
    validateattributes(maxOrder,    {'numeric'}, {'numel',3,'nonnegative','integer'}, ...
        mfilename, 'maxOrder');
    validateattributes(maxSeasonal, {'numeric'}, {'numel',3,'nonnegative','integer'}, ...
        mfilename, 'maxSeasonal');

    crit = lower(char(data.Criterion));
    keep = namedargs2cell(rmfield(options, 'Criterion'));
    if ~any(strcmp(crit, {'aic','bic'}))
        error('timeSeriesPreparation:tsAutoSarima:criterion', ...
            'Criterion must be ''aic'' or ''bic'' (case-insensitive); got ''%s''.', crit);
    end

    maxp = maxOrder(1); maxd = maxOrder(2); maxq = maxOrder(3);
    maxP = maxSeasonal(1); maxD = maxSeasonal(2); maxQ = maxSeasonal(3);

    % With CSS every candidate is conditioned so that its residuals cover
    % the same samples x(cTot+1:end), whatever its orders and its
    % differencing; the likelihoods then compare (N-008).
    isCss = ~isfield(options, 'Method') || strcmpi(string(data.Method), "css");
    cTot = maxd + s*maxD + max(maxp + s*maxP, maxq + s*maxQ);

    orders = local_orderGrid(maxOrder, maxSeasonal);   % rows [p d q P D Q]
    rows = [];  models = {};
    for g = 1:size(orders, 1)
        p = orders(g,1); d = orders(g,2); q = orders(g,3);
        P = orders(g,4); D = orders(g,5); Q = orders(g,6);
        try
            extra = {};
            if isCss, extra = {'NCondition', cTot - d - s*D}; end
            mdl = timeSeriesPreparation.tsmodels.tsFitSarima(x, [p d q], [P D Q], s, ...
                keep{:}, extra{:});
            switch crit
                case 'aic', critValue = mdl.aic;
                case 'bic', critValue = mdl.bic;
            end
            if ~isfinite(critValue), continue; end
            rows(end+1,:) = [p d q P D Q critValue mdl.aic mdl.bic]; %#ok<AGROW>
            models{end+1} = mdl;                                      %#ok<AGROW>
        catch
            % skip orders that fail to fit / are too short
        end
    end

    if isempty(rows)
        error('timeSeriesPreparation:tsAutoSarima:noFit', ...
            'No SARIMA order in the grid could be fitted to the series.');
    end

    [~, ix] = sortrows(rows, 7);
    tbl  = rows(ix, :);
    best = models{ix(1)};
end

% ----------------------------------------------------------------------
function orders = local_orderGrid(maxOrder, maxSeasonal)
% Every order [p d q P D Q] of the rectangular grid except the all-zero
% one, one per row, in the order of six nested loops with p outermost and
% Q innermost (so that ties in the criterion sort as in v1.3.1): ndgrid's
% first output varies fastest, so Q comes first and p last.
    [Qg, Dg, Pg, qg, dg, pg] = ndgrid(0:maxSeasonal(3), 0:maxSeasonal(2), ...
        0:maxSeasonal(1), 0:maxOrder(3), 0:maxOrder(2), 0:maxOrder(1));
    orders = [pg(:) dg(:) qg(:) Pg(:) Dg(:) Qg(:)];
    orders(all(orders == 0, 2), :) = [];
end

function data = dataArguments(data)
% The data this function takes by name: what is no option (options standard, section 2).
arguments
    data.Criterion {mustBeTextScalar} = 'aic'
    data.Method
    data.Constant
    data.Display
    data.MaxIter
    data.NStart
end
end
