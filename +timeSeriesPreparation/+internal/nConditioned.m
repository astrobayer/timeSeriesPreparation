function c = nConditioned(model)
%NCONDITIONED  Number of leading residuals a fit fixes at zero (no innovations).
%
%   SYNTAX
%     c = timeSeriesPreparation.internal.nConditioned(model)
%
%   DESCRIPTION
%     Internal helper of timeSeriesPreparation.tsmodels (tsCheckResiduals
%     and tsForecast's bootstrap pool). A conditional fit starts its
%     residual recursion after c samples and sets the first c residuals to
%     zero; they are no innovations and must not enter a residual
%     statistic or a bootstrap pool.
%       - CSS (tsFitArima, tsFitSarima): the model's field condition; for
%         a model without it (sigtools v1.3.1) max(p, q), or the expanded
%         orders of a SARIMA model.
%       - Yule-Walker (tsFitArima Method "yw", 2.3.0): p, the residual
%         recursion starts at p + 1.
%       - Exact ML: 0.
%     Moved here in 2.3.0 from the two identical local copies of
%     tsCheckResiduals and tsForecast; the "yw" branch is new.
%
%   INPUTS
%     model  (1,1) struct   -   A fit of tsFitArima or tsFitSarima (fields
%                               method and, where present, condition, p,
%                               q, arExpanded, maExpanded).
%
%   OUTPUTS
%     c  (1,1) double   -   Leading residuals fixed at zero, >= 0.
%
%   ACCURACY
%     Exact.
%
%   ERRORS
%     (none)
%
%   EXAMPLE
%     % A CSS ARMA(2,1) fit without Condition: c = 2.
%     % c = timeSeriesPreparation.internal.nConditioned(struct('method', 'css', 'p', 2, 'q', 1))
%  
%
%   LIMITATIONS
%     A model without the field method counts as exact ML (c = 0).
%
%   REFERENCES
%     G. E. P. Box, G. M. Jenkins, G. C. Reinsel, G. M. Ljung (2015), Time
%     Series Analysis: Forecasting and Control, 5th ed., Wiley.
%
%   See also timeSeriesPreparation.tsmodels.tsCheckResiduals, timeSeriesPreparation.tsmodels.tsForecast.
%
%   ---------------------------------------------------------------------
%   timeSeriesPreparation v2.3.2 | 2026-12-05 14:00 (CET, UTC+01:00) | Matthias Weigelt with the help of Claude Code (Anthropic)

    c = 0;
    if ~isfield(model, 'method'), return; end
    if strcmpi(model.method, 'yw')
        c = model.p;                          % Yule-Walker residuals start at p + 1
        return;
    end
    if ~strcmpi(model.method, 'css'), return; end
    if isfield(model, 'condition')
        c = model.condition;
    elseif isfield(model, 'arExpanded')
        c = max(numel(model.arExpanded), numel(model.maExpanded)) - 1;
    else
        c = max(model.p, model.q);
    end
end
