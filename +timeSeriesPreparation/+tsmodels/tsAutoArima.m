function [best, candidates] = tsAutoArima(x, varargin)
%TSAUTOARIMA  Grid search over ARIMA(p,d,q) orders minimising AIC or BIC.
%
%   SYNTAX
%     [best, candidates] = timeSeriesPreparation.tsmodels.tsAutoArima(x)
%     [best, candidates] = timeSeriesPreparation.tsmodels.tsAutoArima(x, maxAR, maxMA, d)
%     [best, candidates] = timeSeriesPreparation.tsmodels.tsAutoArima(x, 3, 3, 0, Criterion = "bic", Method = "css")
%
%   DESCRIPTION
%     Fits every ARIMA(p,d,q) with 0 <= p <= maxAR and 0 <= q <= maxMA,
%     except p = q = 0, by timeSeriesPreparation.tsmodels.tsFitArima, and
%     returns the model with the smallest information criterion. The
%     options other than Criterion that are given are passed on to
%     tsFitArima, whose defaults apply otherwise. An order whose fit raises
%     an error is skipped silently. candidates lists every fitted order,
%     sorted by the criterion (ties keep the grid order: p outer, q
%     inner). AIC = 2 nll + 2 k and BIC = 2 nll + k log(nObs), with k the
%     number of coefficients plus one, as tsFitArima computes them; d is
%     fixed, so all candidates share one differenced series. With Method
%     "css" every order is conditioned on the first max(maxAR, maxMA)
%     samples (tsFitArima's NCondition), so all likelihoods cover the same
%     samples. Base MATLAB only.
%
%   INPUTS
%     x      (:,1) double   -   Series; NaN marks a gap (exact method,
%                               d = 0). Validated by tsFitArima.
%     maxAR  (1,1) double   -   Largest AR order p; [] or omitted: 3.
%     maxMA  (1,1) double   -   Largest MA order q; [] or omitted: 3.
%     d      (1,1) double   -   Differencing order; [] or omitted: 0.
%
%   OPTIONS
%     Criterion  (1,1) string   ["aic"]    "aic" or "bic"
%                                          (case-insensitive).
%     Constant   (1,1) logical  [true]     Passed to tsFitArima.
%     Method     (1,1) string   ["exact"]  Passed to tsFitArima: "exact",
%                                          "css" or "yw".
%     Display    (1,1) string   ["off"]    Passed to tsFitArima.
%     MaxIter    (1,1) double   [2000]     Passed to tsFitArima, > 0.
%
%   OUTPUTS
%     best        (1,1) struct   -   The selected model (see tsFitArima).
%     candidates  (R,6) double   -   One row per fitted order, sorted by
%                                    the criterion: [p q criterion aic bic
%                                    logL]. (tsAutoSarima's table has 9
%                                    columns [p d q P D Q criterion aic
%                                    bic] and no logL.) Named table before
%                                    2.3.0, which shadowed the built-in.
%
%   ACCURACY
%     Each candidate is a tsFitArima fit, so sigtools v1.3.1's numbers but
%     for tsFitArima's fixes of 2.2.0 (TestSigtoolsEquivalence (to 3.0.1) listed them
%     as departures). The selection is only
%     as good as the individual optima (fminsearch from four starts).
%
%   ERRORS
%     Options:
%       timeSeriesPreparation:tsAutoArima:badOption - Criterion is not
%           "aic" or "bic" (case-insensitive).
%       timeSeriesPreparation:tsAutoArima:unknownCriterion - internal
%           guard, unreachable: the arguments block refuses such a
%           Criterion first (badOption).
%     Fit:
%       timeSeriesPreparation:tsAutoArima:noFit - no order of the grid
%           could be fitted, also when tsFitArima refuses a forwarded
%           option (2.3.0; before an incidental MATLAB: error).
%     maxAR, maxMA or d outside their domain are refused by the arguments
%     block with a MATLAB: identifier.
%
%   EXAMPLE
%     % An AR(1) series: the lowest-BIC order with p <= 2, q <= 1, by CSS.
%     x = filter(1, [1 -0.6], randn(RandStream("twister", "Seed", 8), 300, 1));
%     [best, candidates] = timeSeriesPreparation.tsmodels.tsAutoArima(x, 2, 1, 0, Criterion = "bic", Method = "css");
%
%   LIMITATIONS
%     The cost is (maxAR + 1)(maxMA + 1) - 1 fits; exact ML makes a large
%     grid slow. d is not searched. A failing order is skipped without a
%     message. Options passed as one struct are not accepted; pass
%     name-value pairs.
%
%   REFERENCES
%     H. Akaike (1974), IEEE Trans. Autom. Control 19(6), 716-723.
%     G. Schwarz (1978), Ann. Statist. 6(2), 461-464.
%     G. E. P. Box, G. M. Jenkins, G. C. Reinsel, G. M. Ljung (2015), Time
%     Series Analysis: Forecasting and Control, 5th ed., Wiley.
%
%   See also timeSeriesPreparation.tsmodels.tsFitArima, timeSeriesPreparation.tsmodels.tsAutoSarima, timeSeriesPreparation.tsmodels.tsForecast, timeSeriesPreparation.tsmodels.tsModelDisp.
%
%   ---------------------------------------------------------------------
%   timeSeriesPreparation v4.0.0 | 2026-12-05 14:00 (CET, UTC+01:00) | Matthias Weigelt with the help of Claude Code (Anthropic)

    arguments
        x
        % Forwarded to tsFitArima only when given, so that its own
        % defaults and validation apply otherwise, as in v1.3.1.
    end
    arguments (Repeating)
        varargin
    end
    [options, dataPairs, leading] = timeSeriesPreparation.internal.optionsEntry( ...
        "tsAutoArima", ["Criterion" "Constant" "Method" "Display" "MaxIter"], varargin, 3);
    [maxAR, maxMA, d] = leadingArguments(leading{:});
    data = dataArguments(dataPairs{:});
    if isempty(maxAR), maxAR = 3; end
    if isempty(maxMA), maxMA = 3; end
    if isempty(d),     d = 0;     end

    crit = lower(data.Criterion);
    keep = namedargs2cell(rmfield(options, 'Criterion'));
    % CSS conditions every order on the same first max(maxAR, maxMA)
    % samples, so that the likelihoods share one sample and compare
    % (N-008).
    if isfield(options, 'Method') && strcmpi(string(data.Method), "css")
        keep = [keep, {'NCondition', max(maxAR, maxMA)}];
    end

    rows = [];
    models = {};
    for p = 0:maxAR
        for q = 0:maxMA
            if p==0 && q==0, continue; end
            try
                mdl = timeSeriesPreparation.tsmodels.tsFitArima(x, p, d, q, keep{:});
                switch crit
                    case 'aic', critValue = mdl.aic;
                    case 'bic', critValue = mdl.bic;
                    otherwise   % internal guard: mustBeCriterion refuses this first
                        error('timeSeriesPreparation:tsAutoArima:unknownCriterion', ...
                            'Criterion must be "aic" or "bic"; got "%s".', crit);
                end
                rows(end+1,:) = [p q critValue mdl.aic mdl.bic mdl.logL]; %#ok<AGROW>
                models{end+1} = mdl; %#ok<AGROW>
            catch
                % skip orders whose fit fails (too short, not estimable)
            end
        end
    end

    if isempty(rows)
        error('timeSeriesPreparation:tsAutoArima:noFit', ...
            ['No ARIMA order of the grid p <= %d, q <= %d could be fitted ', ...
             '(series too short, or an option tsFitArima refuses).'], maxAR, maxMA);
    end
    [~, ix] = sortrows(rows, 3);
    candidates = rows(ix,:);
    best = models{ix(1)};
end

% ----------------------------------------------------------------------
function mustBeCriterion(v)
% Case-insensitive "aic" or "bic".
    if ~any(strcmpi(v, {'aic','bic'}))
        error('timeSeriesPreparation:tsAutoArima:badOption', ...
            'Criterion must be ''aic'' or ''bic'' (case-insensitive).');
    end
end

function [maxAR, maxMA, d] = leadingArguments(maxAR, maxMA, d)
% The optional positional arguments, as the arguments block declared them.
arguments
    maxAR {mustBeScalarOrEmpty, mustBeNumeric, mustBeNonnegative} = 3
    maxMA {mustBeScalarOrEmpty, mustBeNumeric, mustBeNonnegative} = 3
    d {mustBeScalarOrEmpty, mustBeNumeric, mustBeNonnegative} = 0
end
end

function data = dataArguments(data)
% The data this function takes by name: what is no option (options standard, section 2).
arguments
    data.Criterion {mustBeTextScalar, mustBeCriterion} = 'aic'
    data.Constant
    data.Method
    data.Display
    data.MaxIter
end
end
