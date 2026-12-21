function tsModelDisp(model, varargin)
%TSMODELDISP  Pretty-print a fitted ARIMA or SARIMA model summary.
%
%   SYNTAX
%     timeSeriesPreparation.tsmodels.tsModelDisp(model)
%     timeSeriesPreparation.tsmodels.tsModelDisp(model, FileID = fid, ShowOnScreen = false)
%
%   DESCRIPTION
%     A readable summary of a fit for the command window: the model type
%     and method (flagged when the optimiser did not converge), each
%     coefficient (mu, AR, MA and, for SARIMA, SAR, SMA) with its standard
%     error, sigma^2, the log-likelihood with n and k, the observed count
%     when samples are missing, AIC and BIC, and a Ljung-Box test of the
%     residuals at maxLag = min(20, max(1, floor(n/4))) lags with nParam =
%     p + q (+ P + Q). That default uses model.n, the length of the
%     differenced series; tsCheckResiduals' default uses the observed
%     count instead, so the two can differ for a gapped series. Standard errors are shown only when the model
%     carries a field stdErr; tsFitSarima fits do not compute them, so the
%     column reads '-'. Base MATLAB only.
%
%   INPUTS
%     model  (1,1) struct   -   Fit from tsFitArima, tsFitAR, tsFitMA,
%                               tsFitARMA, tsFitSarima, tsAutoArima or
%                               tsAutoSarima.
%
%   OPTIONS
%     FileID        (1,1) double   -   File identifier from fopen the summary
%                                      also goes to; -1 (default) none
%                                      (ci-admin R8, logbook).
%     ShowOnScreen  (1,1) logical  -   Print the summary on screen (default
%                                      true).
%
%   OUTPUTS
%     (none)
%     Prints to the command window (and to FileID).
%
%   ACCURACY
%     Not applicable, because it prints the model's numbers, rounded to the
%     printed digits (%12.6g for coefficients, %.5g for standard errors),
%     and a Ljung-Box value computed by tsLjungBox.
%
%   ERRORS
%     (none)
%     A model that is not a 1x1 struct is refused by the arguments block,
%     and a missing field by MATLAB, each with a MATLAB: identifier.
%
%   EXAMPLE
%     % Fit an AR(1) and print its summary.
%     x = filter(1, [1 -0.6], randn(RandStream("twister", "Seed", 4), 300, 1));
%     timeSeriesPreparation.tsmodels.tsModelDisp(timeSeriesPreparation.tsmodels.tsFitAR(x, 1));
%
%   LIMITATIONS
%     Output only; nothing is returned. Use tsCheckResiduals for the
%     residual numbers.
%
%   REFERENCES
%     G. M. Ljung, G. E. P. Box (1978), Biometrika 65(2), 297-303.
%     sigtools v1.3.1 HANDOFF (the archive, in docs/dev/inputs to 3.0.1).
%
%   See also timeSeriesPreparation.tsmodels.tsFitArima, timeSeriesPreparation.tsmodels.tsLjungBox, timeSeriesPreparation.tsmodels.tsForecast.
%
%   ---------------------------------------------------------------------
%   timeSeriesPreparation v4.1.0 | 2026-12-05 14:00 (CET, UTC+01:00) | Matthias Weigelt with the help of Claude Code (Anthropic)

    arguments
        model (1,1) struct
    end
    arguments (Repeating)
        varargin
    end
    options = timeSeriesPreparation.internal.optionsEntry("tsModelDisp", string.empty, ...
        varargin);
    say = @(varargin) timeSeriesPreparation.internal.logbook(sprintf(varargin{:}), ...
        options.FileID, options.ShowOnScreen);                 % R8

    if isfield(model,'stdErr'), se = model.stdErr; else, se = []; end
    getSE = @(i) local_se(se, i);
    isSeasonal = isfield(model,'season') && isfield(model,'P');

    say('\n%s   (method: %s', model.type, model.method);
    if isfield(model,'converged') && ~model.converged
        say(', NOT converged');
    end
    say(')\n%s\n', repmat('-',1,48));
    say('  %-9s %12s %12s\n', 'param', 'estimate', 'std.err');

    idx = 1;
    if model.const
        say('  %-9s %12.6g %12s\n', 'mu', model.mu, local_fmt(getSE(idx)));
        idx = idx + 1;
    end
    for i = 1:model.p
        say('  AR(%-5d) %12.6g %12s\n', i, model.ar(i), local_fmt(getSE(idx)));
        idx = idx + 1;
    end
    for j = 1:model.q
        say('  MA(%-5d) %12.6g %12s\n', j, model.ma(j), local_fmt(getSE(idx)));
        idx = idx + 1;
    end
    if isSeasonal
        for i = 1:model.P
            say('  SAR(%-4d) %12.6g %12s\n', i, model.sar(i), local_fmt(getSE(idx)));
            idx = idx + 1;
        end
        for j = 1:model.Q
            say('  SMA(%-4d) %12.6g %12s\n', j, model.sma(j), local_fmt(getSE(idx)));
            idx = idx + 1;
        end
    end
    say('  %-9s %12.6g\n', 'sigma^2', model.sigma2);
    say('%s\n', repmat('-',1,48));
    say('  logL = %.4f   n = %d   k = %d\n', model.logL, model.n, model.k);
    if isfield(model,'nObs') && model.nObs < model.n
        say('  observed = %d / %d  (%d missing)\n', ...
                model.nObs, model.n, model.n - model.nObs);
    end
    say('  AIC  = %.4f   BIC = %.4f\n', model.aic, model.bic);

    maxLag = min(20, max(1, floor(model.n/4)));
    nParam = model.p + model.q;
    if isSeasonal, nParam = nParam + model.P + model.Q; end
    [lbQ, lbP] = timeSeriesPreparation.tsmodels.tsLjungBox(model.resid, maxLag, nParam);
    say('  Ljung-Box(%d): Q = %.3f, p = %.4f\n\n', maxLag, lbQ, lbP);
end

function v = local_se(se, i)
    if ~isempty(se) && i <= numel(se), v = se(i); else, v = NaN; end
end

function s = local_fmt(v)
    if isnan(v), s = '-'; else, s = sprintf('%.5g', v); end
end
