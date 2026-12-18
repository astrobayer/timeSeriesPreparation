function registry = optionsSchemas()
%OPTIONSSCHEMAS  The options targets of the toolbox and the schema of each.
%
%   DESCRIPTION
%     The table the front optionSet reads; see below.
%
%   registry = optionsSchemas()
%
%   The ONE authority for the options of the functions of timeSeriesPreparation: name,
%   default, class, size, range and admitted values (options standard R3). Read
%   by timeSeriesPreparation.optionSet through the common options engine. A target has the
%   name of its function (a class method: Class_method). The rows were
%   generated from the arguments blocks of main by convertToEngine.py, so they
%   state what the blocks stated; a validator the engine does not state itself
%   is run as it is (iRunValidators).
%
%   SYNTAX
%     registry = optionsSchemas()
%
%   INPUTS
%     none
%
%   OUTPUTS
%     registry  (1,1) struct   one field per target, each a (1,1)
%                              function_handle returning the target's
%                              schema: .name, .version, .fields (n,6) cell
%                              {Name, Default, Class, Size, Description,
%                              Extras}, .rules (m,3) cell
%
%   ERRORS
%     none; the engine checks a schema when it reads it
%     (timeSeriesPreparation:options:badSchema)
%
%   ALGORITHM
%     A table of rows; nothing is computed here but derived defaults,
%     which the engine evaluates.
%
%   EXAMPLE
%     r = optionsSchemas(); S = r.("<target>")();   % from timeSeriesPreparation.optionSet
%
%   See also timeSeriesPreparation.optionSet.
%
%   ---------------------------------------------------------------------
%   timeSeriesPreparation v4.0.0 | 2026-12-18 23:10 (CET, UTC+01:00) | Matthias Weigelt with the help of Claude Code (Anthropic)
registry = struct();
    registry.Arc_derive = @iTarget_Arc_derive;
    registry.detectImpulses = @iTarget_detectImpulses;
    registry.detectJumps = @iTarget_detectJumps;
    registry.detectTemplates = @iTarget_detectTemplates;
    registry.hampel = @iTarget_hampel;
    registry.residuals = @iTarget_residuals;
    registry.screen = @iTarget_screen;
    registry.arma2acv = @iTarget_arma2acv;
    registry.arma2psd = @iTarget_arma2psd;
    registry.plotAllanVariance = @iTarget_plotAllanVariance;
    registry.plotPowerSpectrum = @iTarget_plotPowerSpectrum;
    registry.powerSpectrum = @iTarget_powerSpectrum;
    registry.psd2arma = @iTarget_psd2arma;
    registry.spec2acv = @iTarget_spec2acv;
    registry.synthFromArma = @iTarget_synthFromArma;
    registry.synthFromPsd = @iTarget_synthFromPsd;
    registry.synthTimeSeries = @iTarget_synthTimeSeries;
    registry.tsAutoArima = @iTarget_tsAutoArima;
    registry.tsAutoSarima = @iTarget_tsAutoSarima;
    registry.tsFitAR = @iTarget_tsFitAR;
    registry.tsFitARMA = @iTarget_tsFitARMA;
    registry.tsFitArima = @iTarget_tsFitArima;
    registry.tsFitMA = @iTarget_tsFitMA;
    registry.tsFitSarima = @iTarget_tsFitSarima;
    registry.tsForecast = @iTarget_tsForecast;
    registry.tsPacf = @iTarget_tsPacf;
    registry.Arc_requireOneRelease = @iTarget_Arc_requireOneRelease;
    registry.Arc = @iTarget_Arc;
    registry.align = @iTarget_align;
    registry.binnedMap = @iTarget_binnedMap;
    registry.bootstrap = @iTarget_bootstrap;
    registry.checkAlignment = @iTarget_checkAlignment;
    registry.correlate = @iTarget_correlate;
    registry.crnApply = @iTarget_crnApply;
    registry.crnKernel = @iTarget_crnKernel;
    registry.crossval = @iTarget_crossval;
    registry.drivers = @iTarget_drivers;
    registry.exportNetcdf = @iTarget_exportNetcdf;
    registry.fill = @iTarget_fill;
    registry.mask = @iTarget_mask;
    registry.noise = @iTarget_noise;
    registry.noiseReference = @iTarget_noiseReference;
    registry.observability = @iTarget_observability;
    registry.partialCorrelation = @iTarget_partialCorrelation;
    registry.regressDrivers = @iTarget_regressDrivers;
    registry.report = @iTarget_report;
    registry.run = @iTarget_run;
end

% ------------------------------------------------------------------------------------------------
function S = iTarget_detectImpulses()
% The options of timeSeriesPreparation.qc.detectImpulses,
% generated from its arguments block by convertToEngine.py.
S.name = "detectImpulses";
S.version = 1;
S.fields = {
    "Response", [], "double", [NaN NaN], ...
        "see the help of timeSeriesPreparation.qc.detectImpulses", ...
        {"AllowEmpty", true, "AllowNaN", true}
    "Threshold", 5, "double", [1 1], ...
        "see the help of timeSeriesPreparation.qc.detectImpulses", ...
        {"AllowNaN", true}
    "PriorWindow_s", 5, "double", [1 1], ...
        "see the help of timeSeriesPreparation.qc.detectImpulses", ...
        {"AllowNaN", true}
    };
S.rules = cell(0, 3);
end

% ------------------------------------------------------------------------------------------------
function S = iTarget_detectJumps()
% The options of timeSeriesPreparation.qc.detectJumps,
% generated from its arguments block by convertToEngine.py.
S.name = "detectJumps";
S.version = 1;
S.fields = {
    "Model", "level", "string", [1 1], ...
        "see the help of timeSeriesPreparation.qc.detectJumps", ...
        {"Allowed", ["level","slope"]}
    "Penalty", [], "double", [NaN NaN], ...
        "see the help of timeSeriesPreparation.qc.detectJumps", ...
        {"AllowEmpty", true, "AllowNaN", true}
    "MinSegment", [], "double", [NaN NaN], ...
        "see the help of timeSeriesPreparation.qc.detectJumps", ...
        {"AllowEmpty", true, "AllowNaN", true}
    "MaxSegment", Inf, "double", [1 1], ...
        "see the help of timeSeriesPreparation.qc.detectJumps", ...
        {"AllowNaN", true}
    "PriorWindow_s", 60, "double", [1 1], ...
        "see the help of timeSeriesPreparation.qc.detectJumps", ...
        {"AllowNaN", true}
    };
S.rules = cell(0, 3);
end

% ------------------------------------------------------------------------------------------------
function S = iTarget_detectTemplates()
% The options of timeSeriesPreparation.qc.detectTemplates,
% generated from its arguments block by convertToEngine.py.
S.name = "detectTemplates";
S.version = 1;
S.fields = {
    "Satellite", "", "string", [1 1], ...
        "see the help of timeSeriesPreparation.qc.detectTemplates", ...
        {}
    "Threshold", 8, "double", [1 1], ...
        "see the help of timeSeriesPreparation.qc.detectTemplates", ...
        {"AllowNaN", true}
    "PriorWindow_s", 5, "double", [1 1], ...
        "see the help of timeSeriesPreparation.qc.detectTemplates", ...
        {"AllowNaN", true}
    };
S.rules = cell(0, 3);
end

% ------------------------------------------------------------------------------------------------
function S = iTarget_hampel()
% The options of timeSeriesPreparation.qc.hampel,
% generated from its arguments block by convertToEngine.py.
S.name = "hampel";
S.version = 1;
S.fields = {
    "Window", 61, "double", [1 1], ...
        "see the help of timeSeriesPreparation.qc.hampel", ...
        {"AllowNaN", true}
    "Threshold", 4, "double", [1 1], ...
        "see the help of timeSeriesPreparation.qc.hampel", ...
        {"Min", 0, "MinExclusive", true}
    "MinSigma", 0, "double", [1 1], ...
        "see the help of timeSeriesPreparation.qc.hampel", ...
        {"Min", 0}
    };
S.rules = cell(0, 3);
end

% ------------------------------------------------------------------------------------------------
function S = iTarget_residuals()
% The options of timeSeriesPreparation.qc.residuals,
% generated from its arguments block by convertToEngine.py.
S.name = "residuals";
S.version = 1;
S.fields = {
    "Bias", [], "double", [NaN NaN], ...
        "see the help of timeSeriesPreparation.qc.residuals", ...
        {"AllowEmpty", true, "AllowNaN", true}
    "Scale", [], "double", [NaN NaN], ...
        "see the help of timeSeriesPreparation.qc.residuals", ...
        {"AllowEmpty", true, "AllowNaN", true}
    "Whitening", "none", "string", [1 1], ...
        "see the help of timeSeriesPreparation.qc.residuals", ...
        {"Allowed", ["none","difference","highpass"]}
    "Window", [], "double", [NaN NaN], ...
        "see the help of timeSeriesPreparation.qc.residuals", ...
        {"AllowEmpty", true, "AllowNaN", true}
    };
S.rules = cell(0, 3);
end

% ------------------------------------------------------------------------------------------------
function S = iTarget_screen()
% The options of timeSeriesPreparation.qc.screen,
% generated from its arguments block by convertToEngine.py.
S.name = "screen";
S.version = 1;
S.fields = {
    "Bias", [], "double", [NaN NaN], ...
        "see the help of timeSeriesPreparation.qc.screen", ...
        {"AllowEmpty", true, "AllowNaN", true}
    "Scale", [], "double", [NaN NaN], ...
        "see the help of timeSeriesPreparation.qc.screen", ...
        {"AllowEmpty", true, "AllowNaN", true}
    "Whitening", "none", "string", [1 1], ...
        "see the help of timeSeriesPreparation.qc.screen", ...
        {}
    "Window", [], "double", [NaN NaN], ...
        "see the help of timeSeriesPreparation.qc.screen", ...
        {"AllowEmpty", true, "AllowNaN", true}
    "HampelWindow", 61, "double", [1 1], ...
        "see the help of timeSeriesPreparation.qc.screen", ...
        {"AllowNaN", true}
    "HampelThreshold", 4, "double", [1 1], ...
        "see the help of timeSeriesPreparation.qc.screen", ...
        {"AllowNaN", true}
    "HampelMinSigma", 0, "double", [1 1], ...
        "see the help of timeSeriesPreparation.qc.screen", ...
        {"Min", 0}
    "Response", [], "double", [NaN NaN], ...
        "see the help of timeSeriesPreparation.qc.screen", ...
        {"AllowEmpty", true, "AllowNaN", true}
    "ImpulseThreshold", 5, "double", [1 1], ...
        "see the help of timeSeriesPreparation.qc.screen", ...
        {"AllowNaN", true}
    "JumpModel", "level", "string", [1 1], ...
        "see the help of timeSeriesPreparation.qc.screen", ...
        {}
    "JumpPenalty", [], "double", [NaN NaN], ...
        "see the help of timeSeriesPreparation.qc.screen", ...
        {"AllowEmpty", true, "AllowNaN", true}
    "JumpMinSegment", 30, "double", [1 1], ...
        "see the help of timeSeriesPreparation.qc.screen", ...
        {"AllowNaN", true}
    };
S.rules = cell(0, 3);
end

% ------------------------------------------------------------------------------------------------
function S = iTarget_arma2acv()
% The options of timeSeriesPreparation.spectral.arma2acv,
% generated from its arguments block by convertToEngine.py.
S.name = "arma2acv";
S.version = 1;
S.fields = {
    "Output", "acv", "string", [1 1], ...
        "see the help of timeSeriesPreparation.spectral.arma2acv", ...
        {"Validate", @(v) iRunValidators(v, {@(v) mustBeTextOption(v, ["acv" "acf"],  "timeSeriesPreparation:arma2acv:badOption")})}
    "Method", "lyapunov", "string", [1 1], ...
        "see the help of timeSeriesPreparation.spectral.arma2acv", ...
        {"Validate", @(v) iRunValidators(v, {@(v) mustBeTextOption(v, ["lyapunov" "psi"],  "timeSeriesPreparation:arma2acv:badOption")})}
    };
S.rules = cell(0, 3);
end

% ------------------------------------------------------------------------------------------------
function S = iTarget_arma2psd()
% The options of timeSeriesPreparation.spectral.arma2psd,
% generated from its arguments block by convertToEngine.py.
S.name = "arma2psd";
S.version = 1;
S.fields = {
    "Output", "psd", "string", [1 1], ...
        "see the help of timeSeriesPreparation.spectral.arma2psd", ...
        {"Validate", @(v) iRunValidators(v, {@(v) mustBeTextOption(v, ["psd" "asd"],  "timeSeriesPreparation:arma2psd:badOption")})}
    "Sided", "one", "string", [1 1], ...
        "see the help of timeSeriesPreparation.spectral.arma2psd", ...
        {"Validate", @(v) iRunValidators(v, {@(v) mustBeTextOption(v, ["one" "two"],  "timeSeriesPreparation:arma2psd:badOption")})}
    };
S.rules = cell(0, 3);
end

% ------------------------------------------------------------------------------------------------
function S = iTarget_plotAllanVariance()
% The options of timeSeriesPreparation.spectral.plotAllanVariance,
% generated from its arguments block by convertToEngine.py.
S.name = "plotAllanVariance";
S.version = 1;
S.fields = {
    "Level", [], "double", [1 1], ...
        "see the help of timeSeriesPreparation.spectral.plotAllanVariance", ...
        {"AllowEmpty", true, "Min", 0, "MinExclusive", true, "Max", 1, "MaxExclusive", true}
    "CiLevel", [], "double", [1 1], ...
        "see the help of timeSeriesPreparation.spectral.plotAllanVariance", ...
        {"AllowEmpty", true, "Min", 0, "MinExclusive", true, "Max", 1, "MaxExclusive", true}
    };
S.rules = cell(0, 3);
end

% ------------------------------------------------------------------------------------------------
function S = iTarget_plotPowerSpectrum()
% The options of timeSeriesPreparation.spectral.plotPowerSpectrum,
% generated from its arguments block by convertToEngine.py.
S.name = "plotPowerSpectrum";
S.version = 1;
S.fields = {
    "XScale", "log", "string", [1 1], ...
        "see the help of timeSeriesPreparation.spectral.plotPowerSpectrum", ...
        {"Validate", @(v) iRunValidators(v, {@(v) mustBeScale(v)})}
    "YScale", "log", "string", [1 1], ...
        "see the help of timeSeriesPreparation.spectral.plotPowerSpectrum", ...
        {"Validate", @(v) iRunValidators(v, {@(v) mustBeScale(v)})}
    "Unit", "", "string", [1 1], ...
        "see the help of timeSeriesPreparation.spectral.plotPowerSpectrum", ...
        {}
    "Title", "", "string", [1 1], ...
        "see the help of timeSeriesPreparation.spectral.plotPowerSpectrum", ...
        {}
    "ShowSpectralWindow", false, "logical", [1 1], ...
        "see the help of timeSeriesPreparation.spectral.plotPowerSpectrum", ...
        {}
    };
S.rules = cell(0, 3);
end

% ------------------------------------------------------------------------------------------------
function S = iTarget_powerSpectrum()
% The options of timeSeriesPreparation.spectral.powerSpectrum,
% generated from its arguments block by convertToEngine.py.
S.name = "powerSpectrum";
S.version = 1;
S.fields = {
    "Label", "Series 1", "string", [1 1], ...
        "see the help of timeSeriesPreparation.spectral.powerSpectrum", ...
        {}
    "Type", "psd", "string", [1 1], ...
        "see the help of timeSeriesPreparation.spectral.powerSpectrum", ...
        {"Validate", @(v) iRunValidators(v, {@(v) mustBeTextOption(v, ["psd" "amplitude"],  "timeSeriesPreparation:powerSpectrum:badOption")})}
    "Detrend", "linear", "string", [1 1], ...
        "see the help of timeSeriesPreparation.spectral.powerSpectrum", ...
        {"Validate", @(v) iRunValidators(v, {@(v) mustBeTextOption(v,  ["none" "mean" "linear"], "timeSeriesPreparation:powerSpectrum:badOption")})}
    "Window", "hann", "string", [1 1], ...
        "see the help of timeSeriesPreparation.spectral.powerSpectrum", ...
        {"Validate", @(v) iRunValidators(v, {@(v) mustBeTextOption(v, ["hann" "hamming"  "blackman" "blackmanharris" "nuttall" "flattop" "kaiser" "tukey"  "gauss" "bartlett" "rect" "rectangular" "none"],  "timeSeriesPreparation:powerSpectrum:badOption")})}
    "Overlap", 0.5, "double", [1 1], ...
        "see the help of timeSeriesPreparation.spectral.powerSpectrum", ...
        {"Min", 0, "Max", 1, "MaxExclusive", true}
    "LombMethod", "gls", "string", [1 1], ...
        "see the help of timeSeriesPreparation.spectral.powerSpectrum", ...
        {"Validate", @(v) iRunValidators(v, {@(v) mustBeTextOption(v,  ["gls" "classic"], "timeSeriesPreparation:powerSpectrum:badOption")})}
    "Oversample", 4, "double", [1 1], ...
        "see the help of timeSeriesPreparation.spectral.powerSpectrum", ...
        {"Min", 1}
    "NyquistMode", "median", "string", [1 1], ...
        "see the help of timeSeriesPreparation.spectral.powerSpectrum", ...
        {"Validate", @(v) iRunValidators(v, {@(v) mustBeTextOption(v,  ["median" "min" "mean"], "timeSeriesPreparation:powerSpectrum:badOption")})}
    "UniformGridTolerance", 1e-6, "double", [1 1], ...
        "see the help of timeSeriesPreparation.spectral.powerSpectrum", ...
        {"Min", 0, "MinExclusive", true}
    "FAPMethod", "analytic", "string", [1 1], ...
        "see the help of timeSeriesPreparation.spectral.powerSpectrum", ...
        {"Validate", @(v) iRunValidators(v, {@(v) mustBeTextOption(v,  ["analytic" "bootstrap"], "timeSeriesPreparation:powerSpectrum:badOption")})}
    "NBoot", 1000, "double", [1 1], ...
        "see the help of timeSeriesPreparation.spectral.powerSpectrum", ...
        {"Min", 10}
    "NPeaks", 0, "double", [1 1], ...
        "see the help of timeSeriesPreparation.spectral.powerSpectrum", ...
        {"Min", 0}
    "UniformTol", [], "double", [1 1], ...
        "see the help of timeSeriesPreparation.spectral.powerSpectrum", ...
        {"AllowEmpty", true, "Min", 0, "MinExclusive", true}
    "NBootstrap", [], "double", [1 1], ...
        "see the help of timeSeriesPreparation.spectral.powerSpectrum", ...
        {"AllowEmpty", true, "Min", 10}
    };
S.rules = cell(0, 3);
end

% ------------------------------------------------------------------------------------------------
function S = iTarget_psd2arma()
% The options of timeSeriesPreparation.spectral.psd2arma,
% generated from its arguments block by convertToEngine.py.
S.name = "psd2arma";
S.version = 1;
S.fields = {
    "InputType", "psd", "string", [1 1], ...
        "see the help of timeSeriesPreparation.spectral.psd2arma", ...
        {"Validate", @(v) iRunValidators(v, {@(v) mustBeTextOption(v, ["psd","asd"],  "timeSeriesPreparation:psd2arma:badOption")})}
    "Sided", "one", "string", [1 1], ...
        "see the help of timeSeriesPreparation.spectral.psd2arma", ...
        {"Validate", @(v) iRunValidators(v, {@(v) mustBeTextOption(v, ["one","two"],  "timeSeriesPreparation:psd2arma:badOption")})}
    "MaxOrder", 30, "double", [1 1], ...
        "see the help of timeSeriesPreparation.spectral.psd2arma", ...
        {"Integer", true, "Min", 0, "MinExclusive", true}
    "OrderCriterion", "tol", "string", [1 1], ...
        "see the help of timeSeriesPreparation.spectral.psd2arma", ...
        {"Validate", @(v) iRunValidators(v, {@(v) mustBeTextOption(v,  ["tol","aic"], "timeSeriesPreparation:psd2arma:badOption")})}
    "Tol", 0.5, "double", [1 1], ...
        "see the help of timeSeriesPreparation.spectral.psd2arma", ...
        {"Min", 0, "MinExclusive", true}
    "NFrequencies", 2048, "double", [1 1], ...
        "see the help of timeSeriesPreparation.spectral.psd2arma", ...
        {"Integer", true, "Min", 0, "MinExclusive", true}
    "InterpMethod", "pchip", "string", [1 1], ...
        "see the help of timeSeriesPreparation.spectral.psd2arma", ...
        {}
    "NoiseVariance", 1, "double", [1 1], ...
        "see the help of timeSeriesPreparation.spectral.psd2arma", ...
        {"Min", 0, "MinExclusive", true}
    "EnforceStability", true, "logical", [1 1], ...
        "see the help of timeSeriesPreparation.spectral.psd2arma", ...
        {}
    "EnforceMinPhaseZeros", true, "logical", [1 1], ...
        "see the help of timeSeriesPreparation.spectral.psd2arma", ...
        {}
    "Method", "invfreqz", "string", [1 1], ...
        "see the help of timeSeriesPreparation.spectral.psd2arma", ...
        {"Validate", @(v) iRunValidators(v, {@(v) mustBeTextOption(v, ["invfreqz","stmcb"],  "timeSeriesPreparation:psd2arma:badOption")})}
    "MaxIter", 30, "double", [1 1], ...
        "see the help of timeSeriesPreparation.spectral.psd2arma", ...
        {"Integer", true, "Min", 0, "MinExclusive", true}
    "NFFT", [], "double", [1 1], ...
        "see the help of timeSeriesPreparation.spectral.psd2arma", ...
        {"AllowEmpty", true, "Integer", true, "Min", 0, "MinExclusive", true}
    };
S.rules = cell(0, 3);
end

% ------------------------------------------------------------------------------------------------
function S = iTarget_spec2acv()
% The options of timeSeriesPreparation.spectral.spec2acv,
% generated from its arguments block by convertToEngine.py.
S.name = "spec2acv";
S.version = 1;
S.fields = {
    "InputType", "psd", "string", [1 1], ...
        "see the help of timeSeriesPreparation.spectral.spec2acv", ...
        {"Validate", @(v) iRunValidators(v, {@(v) mustBeTextOption(v, ["psd","asd"],  "timeSeriesPreparation:spec2acv:badOption")})}
    "Sided", "one", "string", [1 1], ...
        "see the help of timeSeriesPreparation.spectral.spec2acv", ...
        {"Validate", @(v) iRunValidators(v, {@(v) mustBeTextOption(v, ["one","two"],  "timeSeriesPreparation:spec2acv:badOption")})}
    "Output", "acv", "string", [1 1], ...
        "see the help of timeSeriesPreparation.spectral.spec2acv", ...
        {"Validate", @(v) iRunValidators(v, {@(v) mustBeTextOption(v, ["acv","acf"],  "timeSeriesPreparation:spec2acv:badOption")})}
    "Method", "ifft", "string", [1 1], ...
        "see the help of timeSeriesPreparation.spectral.spec2acv", ...
        {"Validate", @(v) iRunValidators(v, {@(v) mustBeTextOption(v, ["ifft","direct"],  "timeSeriesPreparation:spec2acv:badOption")})}
    "ResampleSpace", "auto", "string", [1 1], ...
        "see the help of timeSeriesPreparation.spectral.spec2acv", ...
        {"Validate", @(v) iRunValidators(v, {@(v) mustBeTextOption(v,  ["auto","linear","loglog"],  "timeSeriesPreparation:spec2acv:badOption")})}
    "Taper", "none", "string", [1 1], ...
        "see the help of timeSeriesPreparation.spectral.spec2acv", ...
        {"Validate", @(v) iRunValidators(v, {@(v) mustBeTextOption(v,  ["none","cosine","hann","hamming","blackman","gauss","tukey","exp"],  "timeSeriesPreparation:spec2acv:badOption")})}
    "Smooth", "none", "string", [1 1], ...
        "see the help of timeSeriesPreparation.spectral.spec2acv", ...
        {"Validate", @(v) iRunValidators(v, {@(v) mustBeTextOption(v,  ["none","boxcar","triangle","cosine","hann","gauss","octave"],  "timeSeriesPreparation:spec2acv:badOption")})}
    "NanPolicy", "interp", "string", [1 1], ...
        "see the help of timeSeriesPreparation.spectral.spec2acv", ...
        {"Validate", @(v) iRunValidators(v, {@(v) mustBeTextOption(v,  ["interp","zero","error"],  "timeSeriesPreparation:spec2acv:badOption")})}
    };
S.rules = cell(0, 3);
end

% ------------------------------------------------------------------------------------------------
function S = iTarget_synthFromArma()
% The options of timeSeriesPreparation.spectral.synthFromArma,
% generated from its arguments block by convertToEngine.py.
S.name = "synthFromArma";
S.version = 1;
S.fields = cell(0, 6);
S.rules = cell(0, 3);
end

% ------------------------------------------------------------------------------------------------
function S = iTarget_synthFromPsd()
% The options of timeSeriesPreparation.spectral.synthFromPsd,
% generated from its arguments block by convertToEngine.py.
S.name = "synthFromPsd";
S.version = 1;
S.fields = {
    "InputType", "psd", "string", [1 1], ...
        "see the help of timeSeriesPreparation.spectral.synthFromPsd", ...
        {}
    };
S.rules = cell(0, 3);
end

% ------------------------------------------------------------------------------------------------
function S = iTarget_synthTimeSeries()
% The options of timeSeriesPreparation.spectral.synthTimeSeries,
% generated from its arguments block by convertToEngine.py.
S.name = "synthTimeSeries";
S.version = 1;
S.fields = {
    "InputType", "psd", "string", [1 1], ...
        "see the help of timeSeriesPreparation.spectral.synthTimeSeries", ...
        {"Validate", @(v) iRunValidators(v, {@(v) mustBeTextOption(v, ["psd" "asd"],  "timeSeriesPreparation:synthTimeSeries:badOption")})}
    };
S.rules = cell(0, 3);
end

% ------------------------------------------------------------------------------------------------
function S = iTarget_tsAutoArima()
% The options of timeSeriesPreparation.tsmodels.tsAutoArima,
% generated from its arguments block by convertToEngine.py.
S.name = "tsAutoArima";
S.version = 1;
S.fields = cell(0, 6);
S.rules = cell(0, 3);
end

% ------------------------------------------------------------------------------------------------
function S = iTarget_tsAutoSarima()
% The options of timeSeriesPreparation.tsmodels.tsAutoSarima,
% generated from its arguments block by convertToEngine.py.
S.name = "tsAutoSarima";
S.version = 1;
S.fields = cell(0, 6);
S.rules = cell(0, 3);
end

% ------------------------------------------------------------------------------------------------
function S = iTarget_tsFitAR()
% The options of timeSeriesPreparation.tsmodels.tsFitAR,
% generated from its arguments block by convertToEngine.py.
S.name = "tsFitAR";
S.version = 1;
S.fields = cell(0, 6);
S.rules = cell(0, 3);
end

% ------------------------------------------------------------------------------------------------
function S = iTarget_tsFitARMA()
% The options of timeSeriesPreparation.tsmodels.tsFitARMA,
% generated from its arguments block by convertToEngine.py.
S.name = "tsFitARMA";
S.version = 1;
S.fields = cell(0, 6);
S.rules = cell(0, 3);
end

% ------------------------------------------------------------------------------------------------
function S = iTarget_tsFitArima()
% The options of timeSeriesPreparation.tsmodels.tsFitArima,
% generated from its arguments block by convertToEngine.py.
S.name = "tsFitArima";
S.version = 1;
S.fields = cell(0, 6);
S.rules = cell(0, 3);
end

% ------------------------------------------------------------------------------------------------
function S = iTarget_tsFitMA()
% The options of timeSeriesPreparation.tsmodels.tsFitMA,
% generated from its arguments block by convertToEngine.py.
S.name = "tsFitMA";
S.version = 1;
S.fields = cell(0, 6);
S.rules = cell(0, 3);
end

% ------------------------------------------------------------------------------------------------
function S = iTarget_tsFitSarima()
% The options of timeSeriesPreparation.tsmodels.tsFitSarima,
% generated from its arguments block by convertToEngine.py.
S.name = "tsFitSarima";
S.version = 1;
S.fields = cell(0, 6);
S.rules = cell(0, 3);
end

% ------------------------------------------------------------------------------------------------
function S = iTarget_tsForecast()
% The options of timeSeriesPreparation.tsmodels.tsForecast,
% generated from its arguments block by convertToEngine.py.
S.name = "tsForecast";
S.version = 1;
S.fields = cell(0, 6);
S.rules = cell(0, 3);
end

% ------------------------------------------------------------------------------------------------
function S = iTarget_tsPacf()
% The options of timeSeriesPreparation.tsmodels.tsPacf,
% generated from its arguments block by convertToEngine.py.
S.name = "tsPacf";
S.version = 1;
S.fields = cell(0, 6);
S.rules = cell(0, 3);
end

% ------------------------------------------------------------------------------------------------
function S = iTarget_Arc_requireOneRelease()
% The options of timeSeriesPreparation.Arc.requireOneRelease,
% generated from its arguments block by convertToEngine.py.
S.name = "Arc_requireOneRelease";
S.version = 1;
S.fields = {
    "AllowMixedRelease", false, "logical", [1 1], ...
        "see the help of timeSeriesPreparation.Arc.requireOneRelease", ...
        {}
    };
S.rules = cell(0, 3);
end

% ------------------------------------------------------------------------------------------------
function S = iTarget_Arc()
% The options of timeSeriesPreparation.Arc,
% generated from its arguments block by convertToEngine.py.
S.name = "Arc";
S.version = 1;
S.fields = {
    "Columns", strings(1, 0), "string", [1 NaN], ...
        "see the help of timeSeriesPreparation.Arc", ...
        {}
    "Frame", "", "string", [1 1], ...
        "see the help of timeSeriesPreparation.Arc", ...
        {}
    "AllowMixedRelease", false, "logical", [1 1], ...
        "see the help of timeSeriesPreparation.Arc", ...
        {}
    };
S.rules = cell(0, 3);
end

% ------------------------------------------------------------------------------------------------
function S = iTarget_align()
% The options of timeSeriesPreparation.align,
% generated from its arguments block by convertToEngine.py.
S.name = "align";
S.version = 1;
S.fields = {
    "Method", "pchip", "string", [1 1], ...
        "see the help of timeSeriesPreparation.align", ...
        {"Allowed", ["pchip" "makima" "spline" "linear"]}
    "MaxGap", [], "double", [1 1], ...
        "see the help of timeSeriesPreparation.align", ...
        {"AllowEmpty", true, "Min", 0, "MinExclusive", true}
    };
S.rules = cell(0, 3);
end

% ------------------------------------------------------------------------------------------------
function S = iTarget_binnedMap()
% The options of timeSeriesPreparation.binnedMap,
% generated from its arguments block by convertToEngine.py.
S.name = "binnedMap";
S.version = 1;
S.fields = {
    "EdgesA", [], "double", [NaN NaN], ...
        "see the help of timeSeriesPreparation.binnedMap", ...
        {"AllowEmpty", true, "AllowNaN", true}
    "EdgesB", [], "double", [NaN NaN], ...
        "see the help of timeSeriesPreparation.binnedMap", ...
        {"AllowEmpty", true, "AllowNaN", true}
    };
S.rules = cell(0, 3);
end

% ------------------------------------------------------------------------------------------------
function S = iTarget_bootstrap()
% The options of timeSeriesPreparation.bootstrap,
% generated from its arguments block by convertToEngine.py.
S.name = "bootstrap";
S.version = 1;
S.fields = {
    "NBoot", 1000, "double", [1 1], ...
        "see the help of timeSeriesPreparation.bootstrap", ...
        {"Integer", true, "Min", 2}
    "BlockLength", [], "double", [1 1], ...
        "see the help of timeSeriesPreparation.bootstrap", ...
        {"AllowEmpty", true, "Integer", true, "Min", 0, "MinExclusive", true}
    "Seed", 0, "double", [1 1], ...
        "see the help of timeSeriesPreparation.bootstrap", ...
        {"Integer", true, "Min", 0}
    "Stage", "bootstrap", "string", [1 1], ...
        "see the help of timeSeriesPreparation.bootstrap", ...
        {}
    "Level", 0.6827, "double", [1 1], ...
        "see the help of timeSeriesPreparation.bootstrap", ...
        {"Min", 0, "MinExclusive", true, "Max", 1, "MaxExclusive", true}
    };
S.rules = cell(0, 3);
end

% ------------------------------------------------------------------------------------------------
function S = iTarget_checkAlignment()
% The options of timeSeriesPreparation.checkAlignment,
% generated from its arguments block by convertToEngine.py.
S.name = "checkAlignment";
S.version = 1;
S.fields = {
    "MaxLag", 60, "double", [1 1], ...
        "see the help of timeSeriesPreparation.checkAlignment", ...
        {"Min", 0, "MinExclusive", true, "Max", realmax}
    "Threshold", 1, "double", [1 1], ...
        "see the help of timeSeriesPreparation.checkAlignment", ...
        {"Min", 0, "Max", realmax}
    "Step", 1, "double", [1 1], ...
        "see the help of timeSeriesPreparation.checkAlignment", ...
        {"Min", 0, "MinExclusive", true, "Max", realmax}
    "Method", "pchip", "string", [1 1], ...
        "see the help of timeSeriesPreparation.checkAlignment", ...
        {"Allowed", ["pchip" "makima" "spline" "linear"]}
    "MaxGap", [], "double", [1 1], ...
        "see the help of timeSeriesPreparation.checkAlignment", ...
        {"AllowEmpty", true, "Min", 0, "MinExclusive", true}
    };
S.rules = cell(0, 3);
end

% ------------------------------------------------------------------------------------------------
function S = iTarget_correlate()
% The options of timeSeriesPreparation.correlate,
% generated from its arguments block by convertToEngine.py.
S.name = "correlate";
S.version = 1;
S.fields = {
    "MaxLag", [], "double", [1 1], ...
        "see the help of timeSeriesPreparation.correlate", ...
        {"AllowEmpty", true, "Integer", true, "Min", 0}
    "AcfMaxLag", [], "double", [1 1], ...
        "see the help of timeSeriesPreparation.correlate", ...
        {"AllowEmpty", true, "Integer", true, "Min", 0}
    "BootLags", 0, "double", [NaN NaN], ...
        "see the help of timeSeriesPreparation.correlate", ...
        {"Integer", true}
    "NBoot", 1000, "double", [1 1], ...
        "see the help of timeSeriesPreparation.correlate", ...
        {"Integer", true, "Min", 2}
    "BlockLength", [], "double", [1 1], ...
        "see the help of timeSeriesPreparation.correlate", ...
        {"AllowEmpty", true, "Integer", true, "Min", 0, "MinExclusive", true}
    "Seed", 0, "double", [1 1], ...
        "see the help of timeSeriesPreparation.correlate", ...
        {"Integer", true, "Min", 0}
    "Stage", "correlate", "string", [1 1], ...
        "see the help of timeSeriesPreparation.correlate", ...
        {}
    "Level", 0.6827, "double", [1 1], ...
        "see the help of timeSeriesPreparation.correlate", ...
        {"Min", 0, "MinExclusive", true, "Max", 1, "MaxExclusive", true}
    "AcfLags", [], "double", [1 1], ...
        "see the help of timeSeriesPreparation.correlate", ...
        {"AllowEmpty", true, "Integer", true, "Min", 0}
    };
S.rules = cell(0, 3);
end

% ------------------------------------------------------------------------------------------------
function S = iTarget_crnApply()
% The options of timeSeriesPreparation.crnApply,
% generated from its arguments block by convertToEngine.py.
S.name = "crnApply";
S.version = 1;
S.fields = {
    "Derivative", 0, "double", [1 1], ...
        "see the help of timeSeriesPreparation.crnApply", ...
        {"Allowed", [0 1 2], "AllowNaN", true}
    };
S.rules = cell(0, 3);
end

% ------------------------------------------------------------------------------------------------
function S = iTarget_crnKernel()
% The options of timeSeriesPreparation.crnKernel,
% generated from its arguments block by convertToEngine.py.
S.name = "crnKernel";
S.version = 1;
S.fields = {
    "Fs", [], "double", [1 1], ...
        "see the help of timeSeriesPreparation.crnKernel", ...
        {"AllowEmpty", true, "Min", 0, "MinExclusive", true, "Max", realmax}
    "Nc", [], "double", [1 1], ...
        "see the help of timeSeriesPreparation.crnKernel", ...
        {"AllowEmpty", true, "Min", 0, "MinExclusive", true, "Max", realmax}
    "Tf", [], "double", [1 1], ...
        "see the help of timeSeriesPreparation.crnKernel", ...
        {"AllowEmpty", true, "Min", 0, "MinExclusive", true, "Max", realmax}
    "B", [], "double", [1 1], ...
        "see the help of timeSeriesPreparation.crnKernel", ...
        {"AllowEmpty", true, "Min", 0, "MinExclusive", true, "Max", realmax}
    "F0", [], "double", [1 1], ...
        "see the help of timeSeriesPreparation.crnKernel", ...
        {"AllowEmpty", true, "Min", 0, "Max", realmax}
    };
S.rules = cell(0, 3);
end

% ------------------------------------------------------------------------------------------------
function S = iTarget_crossval()
% The options of timeSeriesPreparation.crossval,
% generated from its arguments block by convertToEngine.py.
S.name = "crossval";
S.version = 1;
S.fields = {
    "Folds", 5, "double", [1 1], ...
        "see the help of timeSeriesPreparation.crossval", ...
        {"Integer", true, "Min", 2}
    "Buffer", [], "double", [1 1], ...
        "see the help of timeSeriesPreparation.crossval", ...
        {"AllowEmpty", true, "Integer", true, "Min", 0}
    "Gap", [], "double", [1 1], ...
        "see the help of timeSeriesPreparation.crossval", ...
        {"AllowEmpty", true, "Integer", true, "Min", 0}
    };
S.rules = cell(0, 3);
end

% ------------------------------------------------------------------------------------------------
function S = iTarget_drivers()
% The options of timeSeriesPreparation.drivers,
% generated from its arguments block by convertToEngine.py.
S.name = "drivers";
S.version = 1;
S.fields = {
    "Method", "pchip", "string", [1 1], ...
        "see the help of timeSeriesPreparation.drivers", ...
        {"Allowed", ["pchip" "makima" "spline" "linear"]}
    "MaxGap", [], "double", [1 1], ...
        "see the help of timeSeriesPreparation.drivers", ...
        {"AllowEmpty", true, "Min", 0, "MinExclusive", true}
    };
S.rules = cell(0, 3);
end

% ------------------------------------------------------------------------------------------------
function S = iTarget_exportNetcdf()
% The options of timeSeriesPreparation.exportNetcdf,
% generated from its arguments block by convertToEngine.py.
S.name = "exportNetcdf";
S.version = 1;
S.fields = {
    "Overwrite", false, "logical", [1 1], ...
        "see the help of timeSeriesPreparation.exportNetcdf", ...
        {}
    "Created", "", "string", [1 1], ...
        "see the help of timeSeriesPreparation.exportNetcdf", ...
        {}
    };
S.rules = cell(0, 3);
end

% ------------------------------------------------------------------------------------------------
function S = iTarget_fill()
% The options of timeSeriesPreparation.fill,
% generated from its arguments block by convertToEngine.py.
S.name = "fill";
S.version = 1;
S.fields = {
    "Method", "none", "string", [1 1], ...
        "see the help of timeSeriesPreparation.fill", ...
        {"Allowed", ["none" "collocation" "reference"]}
    "MaxGapDuration", [], "double", [1 1], ...
        "see the help of timeSeriesPreparation.fill", ...
        {"AllowEmpty", true, "Min", 0, "MinExclusive", true}
    "Window", [], "double", [1 1], ...
        "see the help of timeSeriesPreparation.fill", ...
        {"AllowEmpty", true, "Integer", true, "Min", 0, "MinExclusive", true}
    "MaxGap", [], "double", [1 1], ...
        "see the help of timeSeriesPreparation.fill", ...
        {"AllowEmpty", true, "Min", 0, "MinExclusive", true}
    };
S.rules = cell(0, 3);
end

% ------------------------------------------------------------------------------------------------
function S = iTarget_mask()
% The options of timeSeriesPreparation.mask,
% generated from its arguments block by convertToEngine.py.
S.name = "mask";
S.version = 1;
S.fields = {
    "RemoveBits", NaN, "double", [NaN NaN], ...
        "see the help of timeSeriesPreparation.mask", ...
        {"AllowNaN", true}
    "SnrFraction", -1, "double", [1 1], ...
        "see the help of timeSeriesPreparation.mask", ...
        {"AllowNaN", true}
    "ThrMargin", NaN, "double", [1 1], ...
        "see the help of timeSeriesPreparation.mask", ...
        {"AllowNaN", true}
    "EclipseMargin", NaN, "double", [1 1], ...
        "see the help of timeSeriesPreparation.mask", ...
        {"AllowNaN", true}
    "CrnEdge", logical.empty, "logical", [1 1], ...
        "see the help of timeSeriesPreparation.mask", ...
        {}
    "CrnPreset", strings(0, 0), "string", [1 1], ...
        "see the help of timeSeriesPreparation.mask", ...
        {}
    };
S.rules = cell(0, 3);
end

% ------------------------------------------------------------------------------------------------
function S = iTarget_noise()
% The options of timeSeriesPreparation.noise,
% generated from its arguments block by convertToEngine.py.
S.name = "noise";
S.version = 1;
S.fields = {
    "Method", "exact", "string", [1 1], ...
        "see the help of timeSeriesPreparation.noise", ...
        {"Allowed", ["exact" "psd"]}
    "AcvMaxLag", [], "double", [1 1], ...
        "see the help of timeSeriesPreparation.noise", ...
        {"AllowEmpty", true, "Integer", true, "Min", 0}
    "LjungBoxLags", [], "double", [1 1], ...
        "see the help of timeSeriesPreparation.noise", ...
        {"AllowEmpty", true, "Integer", true, "Min", 0, "MinExclusive", true}
    "WelchAverages", 32, "double", [1 1], ...
        "see the help of timeSeriesPreparation.noise", ...
        {"Integer", true, "Min", 0, "MinExclusive", true}
    "Seed", 0, "double", [1 1], ...
        "see the help of timeSeriesPreparation.noise", ...
        {"Integer", true, "Min", 0}
    "Stage", "noise", "string", [1 1], ...
        "see the help of timeSeriesPreparation.noise", ...
        {}
    "MaxLag", [], "double", [1 1], ...
        "see the help of timeSeriesPreparation.noise", ...
        {"AllowEmpty", true, "Integer", true, "Min", 0}
    "Lags", [], "double", [1 1], ...
        "see the help of timeSeriesPreparation.noise", ...
        {"AllowEmpty", true, "Integer", true, "Min", 0, "MinExclusive", true}
    };
S.rules = cell(0, 3);
end

% ------------------------------------------------------------------------------------------------
function S = iTarget_noiseReference()
% The options of timeSeriesPreparation.noiseReference,
% generated from its arguments block by convertToEngine.py.
S.name = "noiseReference";
S.version = 1;
S.fields = {
    "Axis", strings(0, 0), "string", [1 1], ...
        "see the help of timeSeriesPreparation.noiseReference", ...
        {}
    "Derivative", 0, "double", [1 1], ...
        "see the help of timeSeriesPreparation.noiseReference", ...
        {"Allowed", [0 1 2], "AllowNaN", true}
    };
S.rules = cell(0, 3);
end

% ------------------------------------------------------------------------------------------------
function S = iTarget_observability()
% The options of timeSeriesPreparation.observability,
% generated from its arguments block by convertToEngine.py.
S.name = "observability";
S.version = 1;
S.fields = {
    "RegressorNames", strings(1, 0), "string", [NaN NaN], ...
        "see the help of timeSeriesPreparation.observability", ...
        {}
    "MinWeightFraction", [], "double", [1 1], ...
        "see the help of timeSeriesPreparation.observability", ...
        {"AllowEmpty", true, "Min", 0, "MinExclusive", true, "Max", 1}
    "Names", strings(1, 0), "string", [NaN NaN], ...
        "see the help of timeSeriesPreparation.observability", ...
        {}
    };
S.rules = cell(0, 3);
end

% ------------------------------------------------------------------------------------------------
function S = iTarget_partialCorrelation()
% The options of timeSeriesPreparation.partialCorrelation,
% generated from its arguments block by convertToEngine.py.
S.name = "partialCorrelation";
S.version = 1;
S.fields = {
    "Names", strings(1, 0), "string", [1 NaN], ...
        "see the help of timeSeriesPreparation.partialCorrelation", ...
        {}
    "NBoot", 1000, "double", [1 1], ...
        "see the help of timeSeriesPreparation.partialCorrelation", ...
        {"Integer", true, "Min", 2}
    "BlockLength", [], "double", [1 1], ...
        "see the help of timeSeriesPreparation.partialCorrelation", ...
        {"AllowEmpty", true, "Integer", true, "Min", 0, "MinExclusive", true}
    "Seed", 0, "double", [1 1], ...
        "see the help of timeSeriesPreparation.partialCorrelation", ...
        {"Integer", true, "Min", 0}
    "Stage", "partialCorrelation", "string", [1 1], ...
        "see the help of timeSeriesPreparation.partialCorrelation", ...
        {}
    "Level", 0.6827, "double", [1 1], ...
        "see the help of timeSeriesPreparation.partialCorrelation", ...
        {"Min", 0, "MinExclusive", true, "Max", 1, "MaxExclusive", true}
    };
S.rules = cell(0, 3);
end

% ------------------------------------------------------------------------------------------------
function S = iTarget_regressDrivers()
% The options of timeSeriesPreparation.regressDrivers,
% generated from its arguments block by convertToEngine.py.
S.name = "regressDrivers";
S.version = 1;
S.fields = {
    "ParameterNames", strings(1, 0), "string", [1 NaN], ...
        "see the help of timeSeriesPreparation.regressDrivers", ...
        {}
    "DriverNames", strings(1, 0), "string", [1 NaN], ...
        "see the help of timeSeriesPreparation.regressDrivers", ...
        {}
    "MaxVif", 10, "double", [1 1], ...
        "see the help of timeSeriesPreparation.regressDrivers", ...
        {"Min", 1}
    "NBoot", 1000, "double", [1 1], ...
        "see the help of timeSeriesPreparation.regressDrivers", ...
        {"Integer", true, "Min", 2}
    "BlockLength", [], "double", [1 1], ...
        "see the help of timeSeriesPreparation.regressDrivers", ...
        {"AllowEmpty", true, "Integer", true, "Min", 0, "MinExclusive", true}
    "Seed", 0, "double", [1 1], ...
        "see the help of timeSeriesPreparation.regressDrivers", ...
        {"Integer", true, "Min", 0}
    "Stage", "regressDrivers", "string", [1 1], ...
        "see the help of timeSeriesPreparation.regressDrivers", ...
        {}
    "Level", 0.6827, "double", [1 1], ...
        "see the help of timeSeriesPreparation.regressDrivers", ...
        {"Min", 0, "MinExclusive", true, "Max", 1, "MaxExclusive", true}
    "Names", strings(1, 0), "string", [1 NaN], ...
        "see the help of timeSeriesPreparation.regressDrivers", ...
        {}
    };
S.rules = cell(0, 3);
end

% ------------------------------------------------------------------------------------------------
function S = iTarget_report()
% The options of timeSeriesPreparation.report,
% generated from its arguments block by convertToEngine.py.
S.name = "report";
S.version = 1;
S.fields = {
    "Visible", "on", "string", [1 1], ...
        "see the help of timeSeriesPreparation.report", ...
        {"Allowed", ["on" "off"]}
    "ExportTo", "", "string", [1 1], ...
        "see the help of timeSeriesPreparation.report", ...
        {}
    };
S.rules = cell(0, 3);
end

% ------------------------------------------------------------------------------------------------
function S = iTarget_run()
% The options of timeSeriesPreparation.run,
% generated from its arguments block by convertToEngine.py.
S.name = "run";
S.version = 1;
S.fields = {
    "Response", [], "double", [NaN NaN], ...
        "see the help of timeSeriesPreparation.run", ...
        {"AllowEmpty", true, "AllowNaN", true}
    "Bias", [], "double", [NaN NaN], ...
        "see the help of timeSeriesPreparation.run", ...
        {"AllowEmpty", true, "AllowNaN", true}
    "Scale", [], "double", [NaN NaN], ...
        "see the help of timeSeriesPreparation.run", ...
        {"AllowEmpty", true, "AllowNaN", true}
    "Names", strings(1, 0), "string", [NaN NaN], ...
        "see the help of timeSeriesPreparation.run", ...
        {}
    };
S.rules = cell(0, 3);
end


% ------------------------------------------------------------------------------------------------
function S = iTarget_Arc_derive()
% The options of timeSeriesPreparation.Arc.derive (written by hand: its arguments block
% defaulted Units to the arc's units, which a schema cannot read; the method fills it).
S.name = "Arc_derive";
S.version = 1;
S.fields = {
    "Units", string.empty, "string", [1 NaN], ...
        "see the help of timeSeriesPreparation.Arc.derive; empty: the arc's units", ...
        {"AllowEmpty", true}
    };
S.rules = cell(0, 3);
end
% ---------------------------------------------------------------------------------------------
function why = iRunValidators(v, checks)
% The MATLAB validators the engine does not state itself, run in order: "" or the first
% message (the engine raises it as <toolbox>:options:badValue).
why = "";
for k = 1:numel(checks)
    try
        checks{k}(v);
    catch err
        why = string(err.message);
        return
    end
end
end
