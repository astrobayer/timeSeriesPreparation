function res = run(arc, varargin)
%RUN  The instrument stages on one arc or a campaign, each run when its input is given.
%
%   SYNTAX
%     res = timeSeriesPreparation.run(arc)
%     res = timeSeriesPreparation.run(arcs, Reference = refs, Config = cfg)
%     res = timeSeriesPreparation.run(arc, Reference = ref, Config = cfg)
%     res = timeSeriesPreparation.run(arc, QualFlags = aux, Thrusters = thr, Eclipse = ecl)
%     res = timeSeriesPreparation.run(arc, Events = ev, Soe = soe, User = remove)
%     res = timeSeriesPreparation.run(arc, Reference = ref, Response = h, Bias = b, Scale = S)
%     res = timeSeriesPreparation.run(arc, Design = X, Names = names)
%     res = timeSeriesPreparation.run(arc, Statistic = f, Loss = g, Drivers = series)
%
%   DESCRIPTION
%     The single point of access at instrument level (CONCEPT 4). The
%     stages of CONCEPT 6.1 run on one arc, and each runs only when its
%     input exists (owner decision 2026-09-24). A stage without its input
%     is skipped and listed with the reason in diagnostics.skipped; no input
%     is assumed. Each stage calls the L2 function(s) listed below, with
%     the settings of Config (default Config(arc), the preset of the arc's
%     product).
%
%     Execution order. The 6.1 table lists QC before align and align before
%     the CRN consistency stage. QC needs the reference on the observation
%     epochs, and the CRN filter needs the reference on its own raw grid, so
%     run executes those three in data order: crn, align, qc. Every other
%     stage keeps its 6.1 position. The order actually run is
%     diagnostics.stages.
%       mask          always: mask(arc, ...) with the sources given
%                     (QualFlags, Thrusters, Eclipse, Events, Soe, User),
%                     cfg.mask, and CrnPreset = cfg.crn.preset, whose
%                     half fit interval is the default margin. Without a
%                     source it adds only what the arc itself implies (the
%                     SNR layer of a KBR1B/LRI1B preset).
%       crn           Reference given and cfg.run.filterReference true:
%                     crnApply(ref, crnKernel(cfg.crn.preset),
%                     OutputEpochs = arc.t). A reference that is not
%                     CRN-filtered is filtered like the L1B data; whether it
%                     is, is the caller's statement ([] = not stated,
%                     skipped).
%       align         Reference given: align(arc, ref) with cfg.align (the
%                     filtered reference if crn ran), and checkAlignment
%                     with cfg.align; its lag verdicts go to flags.
%                     align's layer "alignGap" is added to arc.
%       qc            Reference given and arc with 1 or 3 columns:
%                     qc.screen on arc and the aligned reference, with
%                     Bias, Scale, Response and cfg.qc; the rows it masks
%                     on any axis form the layer "qc". Epochs are passed
%                     as UTC, gpsnsToUtc(arc.t): GPS minus the leap
%                     seconds of the date.
%       templates     cfg.qc.templates true, qc run on 3 columns and the
%                     arc's satellite in the bank: qc.detectTemplates on
%                     the qc residual (UTC epochs) with the THR1B firings
%                     of Thrusters as priors; each class adds its layer
%                     (info.layers, "tplThruster") and its events join
%                     flags.events (X-17).
%       noise         cfg.noise.order given: noise(s, order) with
%                     cfg.noise (maxLag as AcvMaxLag and lags as
%                     LjungBoxLags, both in samples), s the residual arc,
%                     obs - (Bias + ref.obs * Scale') with arc's layers,
%                     when a Reference is given, else arc.
%       gate          Design given: observability(arc, X, RegressorNames
%                     = Names) with cfg.unc.minWeightFraction. Its
%                     minimum-data refusal stops the run.
%       bootstrap     Statistic given: bootstrap(x, Statistic) with
%                     cfg.unc, x = s.obs with removed rows NaN.
%       crossval      Loss given: crossval(x, Loss) with cfg.unc.folds.
%       fill          always: fill(arc, ...) with cfg.fill (maxGap as
%                     MaxGapDuration, in seconds). "none" reports
%                     the gaps. "collocation" fills arc with the noise
%                     model, so it needs the noise stage, and a model of
%                     arc itself: with a Reference the model is the
%                     residual's, and filling arc from it is fill's
%                     deferred method "reference", so it is skipped.
%       correlation   Drivers given, the noise stage run and
%                     cfg.drivers.maxLag given: drivers(arc, Drivers) with
%                     cfg.drivers, then correlate(s, drv, model, maxLag)
%                     with maxLag = cfg.drivers.maxLag in samples and
%                     cfg.unc (NBoot, BlockLength, Level).
%     Seeds: noise, bootstrap and correlate take cfg.run.seed.
%
%     Stage cache (X-14, CONCEPT 6.6; owner decisions 2026-09-25). With
%     cfg.run.cacheDir set, the expensive stages crn, qc, noise and
%     correlation keep their outputs in cacheDir/<stage>/<key>.mat. The
%     key is the SHA-256 (internal.contentHash) of the stage, the toolbox
%     version, the stage's inputs (arcs by content, not provenance) and its
%     settings. A stored key is loaded instead of computed. Each cacheable
%     stage run gets a row in diagnostics.cache (hit, miss, rewritten,
%     unsaved, or off), and the run entry of provenance carries the table.
%     bootstrap and crossval take a function handle, which cannot be
%     hashed, so they are never cached; their row says so. The cheap
%     stages (mask, align, gate, fill) always compute. "" (the default)
%     is off (R5).
%
%     Campaign mode (X-15, CONCEPT 6.6 and 5.2; owner decisions
%     2026-09-26). An Arc array of two or more arcs is a campaign: every
%     arc runs the stages above, and a stage that refuses on one arc stops
%     only that arc; its MException is kept and the campaign continues.
%       inputs      Reference and Thrusters may be an Arc array, QualFlags,
%                   Eclipse, User and Design a cell, with one entry per
%                   arc; any other value is shared by all arcs.
%       seeds       arc k runs with cfg.run.seed + k - 1: it equals the
%                   single run of arcs(k) with that seed. Without a Config,
%                   arc k takes Config(arcs(k)); the campaign settings come
%                   from Config(arcs(1)).
%       release     the arcs share one L1B release unless
%                   cfg.run.mixedRelease is true (Arc.requireOneRelease).
%       parallel    cfg.run.parallel = true runs the arcs in parfor when
%                   canUseParallelPool is true, else serially; the seeds
%                   make both equal. res.parallel says which ran.
%       storage     with cfg.run.outDir set, each arc's result goes to the
%                   MAT v7.3 file outDir/<mission>/<satellite>/<yyyy>/
%                   <yyyy-mm-dd>.mat (GPS date of its first epoch) as
%                   result, with schemaVersion "2" (Arc.SchemaVersion);
%                   an existing file is kept unless cfg.run.overwrite is
%                   true (status "unsaved"), and a file this campaign
%                   wrote is never overwritten. outDir/manifest.json
%                   records the campaign (software, dates, config.hash,
%                   the SHA-256 of toStruct(cfg), and the seed, a DataCite
%                   4.7 block from cfg.export, and per
%                   arc its source files, content hash, files, SHA-256,
%                   status). "" (the default) keeps everything in memory
%                   (R5).
%       format      cfg.run.format (X-18): "mat" (default) writes the MAT
%                   day file, "netcdf" the CF/ACDD file <yyyy-mm-dd>.nc of
%                   exportNetcdf (arc, residual, events) with its PROV-O
%                   sidecar <yyyy-mm-dd>.prov.jsonld, "both" all three.
%                   NetCDF needs cfg.export.creator; without one the
%                   campaign refuses before any arc runs.
%
%   INPUTS
%     arc  (1,:) Arc   -   The observation, or two or more arcs for a
%                          campaign; the product selects the preset.
%
%   OPTIONS
%     Config     (1,1) Config            [Config(arc)]  Settings.
%     Reference  (1,:) Arc               []   Reference with arc's columns
%                                             and units (a model, a second
%                                             instrument); in a campaign
%                                             one per arc, or one shared.
%     QualFlags  (1,1) struct            []   As mask; in a campaign a
%                                             cell, one per arc, or shared.
%     Thrusters  (1,:) Arc               []   As mask (THR1B); in a
%                                             campaign one per arc, or
%                                             shared.
%     Eclipse    (1,1) struct            []   As mask; a cell per arc in a
%                                             campaign, or shared.
%     Events     (:,4) table             []   As mask: tStart, tEnd int64
%                                             GPS ns. Not a qc.eventTable
%                                             (res.flags.events), whose
%                                             tStart, tEnd are UTC
%                                             datetimes; convert those with
%                                             utcToGpsns.
%     Soe        (:,:) table             []   As mask.
%     User       (N,1) logical           []   As mask; a cell per arc in a
%                                             campaign, or shared.
%     Response   (L,1) double            []   Pulse template of qc.screen;
%                                             [] skips its impulse step.
%     Bias       (1,M) double            []   Preliminary bias of the
%                                             residual, as qc.residuals.
%     Scale      (M,M) double            []   Preliminary scale, as
%                                             qc.residuals.
%     Design     (N,P) double            []   Regressors for the gate; a
%                                             cell per arc in a campaign,
%                                             or shared.
%     Names      (1,P) string            []   Their names, passed to
%                                             observability as
%                                             RegressorNames.
%     Statistic  (1,1) function_handle   []   statFcn of bootstrap.
%     Loss       (1,1) function_handle   []   lossFcn of crossval.
%     Drivers    (1,K) struct            []   series of drivers.
%
%   OUTPUTS
%     res  (1,1) struct   -   Exactly these fields, in this order (CONCEPT
%                             4; pinned by TestRun):
%       arc          (1,1) Arc      The observation with its layers,
%                                   weights and fills.
%       reference    Arc or []      The reference on arc.t ([] without one).
%       diagnostics  (1,1) struct   stages (1,:) string, the stages run in
%                                   order; skipped (K,2) table of stage and
%                                   reason; mask (mask's info); alignment
%                                   (checkAlignment's report); qc (struct
%                                   of mask, events and info of qc.screen);
%                                   templates (struct of events and info
%                                   of qc.detectTemplates);
%                                   residual (Arc); noise (noise's model);
%                                   gate (observability's report);
%                                   bootstrap, crossval (struct of the
%                                   result and info); fill (fill's info);
%                                   cache (K,4) table of stage, key,
%                                   status and reason. A field of a
%                                   skipped stage is [].
%       correlation  struct or []   correlate's result.
%       flags        (1,1) struct   events (N,8) qc.eventTable of the
%                                   qc and templates detections, sorted
%                                   by tStart; alignment (1,M) string,
%                                   checkAlignment's verdicts (empty if
%                                   not run); weightFraction, the mean of
%                                   arc.weights; nFilled, the rows filled.
%       config       (1,1) struct   toStruct of the settings used.
%       provenance   (1,:) struct   arc's provenance, ending with the
%                                   "run" entry (stages, skipped, cache,
%                                   configHash). configHash is a 32-bit
%                                   seed, internal.stageSeed of the JSON
%                                   of config as 8 hex digits; it is not
%                                   the manifest's config.hash (SHA-256).
%                             A campaign returns instead:
%       results      (N,1) cell     Each arc's result as above; [] where
%                                   the arc refused.
%       summary      (N,11) table   index, day, mission, satellite, status
%                                   ("ok", "error", "unsaved"),
%                                   identifier, message, file (the MAT
%                                   file, relative to outDir), sha256,
%                                   netcdf (the .nc file), netcdfSha256.
%       errors       (N,1) cell     The MException of each refused arc, or
%                                   [].
%       manifest     struct or []   What manifest.json holds ([] without
%                                   outDir).
%       parallel     (1,1) logical  True if the arcs ran in parfor.
%
%   ACCURACY
%     Each stage's own; run adds no arithmetic but the residual,
%     obs - (Bias + ref.obs * Scale'), qc.residuals' formula. A stage's result
%     equals the direct call of that stage on the same inputs, bit for bit
%     (TestRun).
%
%   ERRORS
%     Input:
%       timeSeriesPreparation:run:inputCount - arc is empty; a per-arc
%           option has another count than the campaign's arcs; one arc
%           gets more than one Reference.
%       timeSeriesPreparation:run:inputFormat - cfg.run.format is not
%           "mat", "netcdf" or "both".
%       timeSeriesPreparation:run:inputHandle - Statistic or Loss is given
%           and is not a function handle.
%       timeSeriesPreparation:run:exportMetadata - a campaign would write
%           NetCDF and cfg.export.creator is empty.
%     State:
%       timeSeriesPreparation:run:fileExists - outDir holds a manifest and
%           cfg.run.overwrite is false (the campaign refuses before any
%           arc runs); in a campaign's summary, a day file that exists.
%     Path:
%       timeSeriesPreparation:path:notAbsolute - cfg.run.outDir or
%           cfg.run.cacheDir is set and not an absolute path (3.0.0).
%     The identifiers of the stages propagate; a stage that refuses stops
%     the run, or in a campaign that arc. Arc:mixedRelease propagates
%     from Arc.requireOneRelease.
%
%   EXAMPLE
%     % A 1 Hz ACT1B-like arc against its signal: mask, align, QC, gaps.
%     t = int64(0:599)' * int64(1e9);
%     aux = struct("obsNames", {{'lin_accl_x'}}, "variableNames", {{'lin_accl_x'}}, "variableFieldNames", {{'lin_accl_x'}}, "variableUnits", struct("lin_accl_x", "m/s2"), "fileName", "ACT1B_2020-01-02_C_04.txt", "product", "ACT1B");
%     s = 1e-7 * sin(2 * pi * (0:599)' / 300);
%     x = s + 1e-9 * randn(RandStream("twister", "Seed", 1), 600, 1);
%     arc = timeSeriesPreparation.Arc(t, x, aux);
%     ref = timeSeriesPreparation.Arc(t, s, aux);
%     res = timeSeriesPreparation.run(arc, Reference = ref);
%     res.diagnostics.stages
%
%   LIMITATIONS
%     qc.screen gets no impulse or jump priors from run. A campaign keeps
%     all results in memory besides writing them; the day files are not
%     locked against a second process. The cache has no eviction and no
%     locking (internal.stageCache). The figures and the HTML page of a
%     result are timeSeriesPreparation.report(res).
%
%   REFERENCES
%     docs/CONCEPT.md sections 4 (result fields), 5.2 (storage), 6.1
%     (stages), 6.5 (gaps), 6.6 (campaigns); HANDOVER X-10 and X-15.
%
%   See also timeSeriesPreparation.report, timeSeriesPreparation.Config, timeSeriesPreparation.gpsnsToUtc, timeSeriesPreparation.internal.stageCache, timeSeriesPreparation.internal.fileSha256, timeSeriesPreparation.mask, timeSeriesPreparation.align, timeSeriesPreparation.qc.screen, timeSeriesPreparation.noise, timeSeriesPreparation.fill, timeSeriesPreparation.correlate.
%
%   ---------------------------------------------------------------------
%   timeSeriesPreparation v4.0.1 | 2026-12-05 14:00 (CET, UTC+01:00) | Matthias Weigelt with the help of Claude Code (Anthropic)

    arguments
        arc timeSeriesPreparation.Arc
    end
    arguments (Repeating)
        varargin
    end
    [options, dataPairs] = timeSeriesPreparation.internal.optionsEntry( ...
        "run", ...
        ["Config", "Reference", "QualFlags", "Thrusters", "Eclipse", "Events", ...
         "Soe", "User", "Design", "Statistic", "Loss", "Drivers"], varargin);
    data = dataArguments(dataPairs{:});
    for dataName = string(fieldnames(data))'
        options.(dataName) = data.(dataName);
    end
    if isempty(arc)
        error("timeSeriesPreparation:run:inputCount", ...
            "run needs at least one arc; got an empty Arc array.");
    end
    for name = ["Statistic" "Loss"]
        if ~isempty(options.(name)) && ~isa(options.(name), "function_handle")
            error("timeSeriesPreparation:run:inputHandle", ...
                "%s must be a function handle; got %s.", name, class(options.(name)));
        end
    end
    if ~isempty(options.Config)
        % The folders run writes are named by their absolute paths
        % (docs/DATA_POOL.md section 1, 3.0.0).
        for name = ["outDir" "cacheDir"]
            folder = string(options.Config.run.(name));
            if strlength(folder) > 0
                timeSeriesPreparation.internal.requireAbsolutePath(folder, "cfg.run." + name);
            end
        end
    end
    if numel(arc) > 1
        res = campaign(reshape(arc, 1, []), options);
        return
    end
    if numel(options.Reference) > 1
        error("timeSeriesPreparation:run:inputCount", ...
            "One arc takes one Reference; got %d. Pass an Arc array as arc for a campaign.", ...
            numel(options.Reference));
    end
    res = runArc(arc, options);
end

% ------------------------------------------------------------------------
% one arc

function res = runArc(arc, options)
% The stages on one arc (CONCEPT 6.1): the single run, and each arc of a
% campaign. Each stage is a local function that takes the run state st
% and returns it changed. They run in data order (crn, align, qc; see the
% help), so the CONCEPT 6.1 row numbers in their comments are not in
% execution order.
    cfg = options.Config;
    if isempty(cfg)
        cfg = timeSeriesPreparation.Config(arc);
    end
    st = initialState(arc, options.Reference, cfg);
    st = maskStage(st, cfg, options);
    st = crnStage(st, cfg);
    st = alignStage(st, cfg);
    st = qcStage(st, cfg, options);
    st = templatesStage(st, cfg, options);
    st = residualStage(st, options);
    st = noiseStage(st, cfg);
    st = gateStage(st, cfg, options);
    st = uncertaintyStages(st, cfg, options);
    st = fillStage(st, cfg);
    st = correlationStageOfRun(st, cfg, options);
    res = runResult(st, cfg);
end

function st = initialState(arc, ref, cfg)
% The run state the stages pass on: the arc, the reference (CRN-filtered
% once crn ran) and its copy on arc.t, and what the result reports.
    st = struct();
    st.arc = arc;
    st.ref = ref;
    st.hasRef = ~isempty(ref);
    st.reference = [];          % the reference on arc.t (alignStage)
    st.series = [];             % the series the noise model describes (residualStage)
    st.noiseModel = [];
    st.qcInfo = [];
    st.correlation = [];
    st.stages = strings(1, 0);
    st.skipped = table(strings(0, 1), strings(0, 1), 'VariableNames', ["stage" "reason"]);
    st.dg = struct("stages", [], "skipped", [], "mask", [], "alignment", [], "qc", [], ...
        "templates", [], "residual", [], "noise", [], "gate", [], "bootstrap", [], ...
        "crossval", [], "fill", [], "cache", []);
    st.cache = struct("dir", string(cfg.run.cacheDir), "table", table(strings(0, 1), ...
        strings(0, 1), strings(0, 1), strings(0, 1), ...
        'VariableNames', ["stage" "key" "status" "reason"]));
    st.flags = struct("events", timeSeriesPreparation.qc.eventTable(), ...
        "alignment", strings(1, 0), "weightFraction", NaN, "nFilled", 0);
end

function st = maskStage(st, cfg, options)
% CONCEPT 6.1 row 1, always. The margins default to half the fit interval
% of the caller's CRN preset, cfg.crn.preset.
    maskCfg = cfg.mask;
    [st.arc, st.dg.mask] = timeSeriesPreparation.mask(st.arc, QualFlags = options.QualFlags, ...
        RemoveBits = maskCfg.removeBits, SnrFraction = orNaN(maskCfg.snrFraction), ...
        Thrusters = options.Thrusters, ThrMargin = orNaN(maskCfg.thrMargin), ...
        Eclipse = options.Eclipse, EclipseMargin = orNaN(maskCfg.eclipseMargin), ...
        Events = options.Events, Soe = options.Soe, CrnEdge = maskCfg.crnEdge, ...
        CrnPreset = cfg.crn.preset, User = options.User);
    st.stages(end+1) = "mask";
end

function st = crnStage(st, cfg)
% CONCEPT 6.1 row 4, run before align: the filter needs the reference on
% its own raw grid.
    if ~st.hasRef
        st.skipped = skip(st.skipped, "crn", "no Reference");
    elseif isempty(cfg.run.filterReference)
        st.skipped = skip(st.skipped, "crn", "cfg.run.filterReference not stated");
    elseif ~cfg.run.filterReference
        st.skipped = skip(st.skipped, "crn", "cfg.run.filterReference is false");
    else
        kernelPreset = cfg.crn.preset;
        refIn = st.ref;
        outputEpochs = st.arc.t;
        [outs, st.cache] = cached(st.cache, "crn", 1, @() timeSeriesPreparation.crnApply(refIn, ...
            timeSeriesPreparation.crnKernel(kernelPreset), OutputEpochs = outputEpochs), ...
            refIn, kernelPreset, outputEpochs);
        st.ref = outs{1};
        st.stages(end+1) = "crn";
    end
end

function st = alignStage(st, cfg)
% CONCEPT 6.1 row 3: the reference onto arc.t, and the lag check.
    if st.hasRef
        alignCfg = cfg.align;
        st.reference = timeSeriesPreparation.align(st.arc, st.ref, Method = alignCfg.method, ...
            MaxGap = alignCfg.maxGap);
        st.dg.alignment = timeSeriesPreparation.checkAlignment(st.arc, st.ref, ...
            MaxLag = alignCfg.maxLag, Threshold = alignCfg.threshold, ...
            Method = alignCfg.method, MaxGap = alignCfg.maxGap);
        st.flags.alignment = st.dg.alignment.verdict;
        st.arc = addLayer(st.arc, "alignGap", st.reference.layers.alignGap);
        st.stages(end+1) = "align";
    else
        st.skipped = skip(st.skipped, "align", "no Reference");
    end
end

function st = qcStage(st, cfg, options)
% CONCEPT 6.1 row 2, after align: qc.screen needs the reference on arc.t.
    nColumns = size(st.arc.obs, 2);
    if ~st.hasRef
        st.skipped = skip(st.skipped, "qc", "no Reference");
    elseif ~(nColumns == 1 || nColumns == 3)
        st.skipped = skip(st.skipped, "qc", ...
            sprintf("qc.screen takes 1 or 3 columns; the arc has %d", nColumns));
    else
        qcCfg = cfg.qc;
        y = st.arc.obs;
        yModel = st.reference.obs;
        epochs = st.arc.t;
        [outs, st.cache] = cached(st.cache, "qc", 3, @() timeSeriesPreparation.qc.screen( ...
            y, yModel, timeSeriesPreparation.gpsnsToUtc(epochs), Bias = options.Bias, ...
            Scale = options.Scale, Whitening = qcCfg.whitening, Window = qcCfg.window, ...
            HampelWindow = qcCfg.hampelWindow, ...
            HampelThreshold = qcCfg.hampelThreshold, HampelMinSigma = hampelFloor(qcCfg), ...
            Response = options.Response, ImpulseThreshold = qcCfg.impulseThreshold, ...
            JumpModel = qcCfg.jumpModel, JumpPenalty = qcCfg.jumpPenalty, ...
            JumpMinSegment = qcCfg.jumpMinSegment), ...
            y, yModel, epochs, options.Bias, options.Scale, options.Response, qcCfg);
        [qcMask, qcEvents, st.qcInfo] = outs{:};
        st.dg.qc = struct("mask", qcMask, "events", qcEvents, "info", st.qcInfo);
        st.flags.events = qcEvents;
        st.arc = addLayer(st.arc, "qc", any(qcMask, 2));
        st.stages(end+1) = "qc";
    end
end

function st = templatesStage(st, cfg, options)
% CONCEPT 6.1 row 2b (X-17): the matched filter of the template bank on
% the qc residual.
    bank = timeSeriesPreparation.qc.templateBank();
    satellite = st.arc.satellite;
    if ~cfg.qc.templates
        st.skipped = skip(st.skipped, "templates", "cfg.qc.templates is false");
    elseif ~any(st.stages == "qc") || size(st.arc.obs, 2) ~= 3
        st.skipped = skip(st.skipped, "templates", "needs the qc stage on 3 columns");
    elseif ~all(structfun(@(b) isfield(b, satellite), bank))
        st.skipped = skip(st.skipped, "templates", ...
            sprintf("the bank has no templates for satellite '%s'", satellite));
    else
        [templateEvents, templateInfo] = timeSeriesPreparation.qc.detectTemplates( ...
            st.qcInfo.residual, Epoch = timeSeriesPreparation.gpsnsToUtc(st.arc.t), ...
            Satellite = satellite, Bank = bank, Priors = thrusterPriors(options.Thrusters));
        st.dg.templates = struct("events", templateEvents, "info", templateInfo);
        st.flags.events = sortrows([st.flags.events; templateEvents], 'tStart');
        for k = 1:numel(templateInfo.classes)
            st.arc = addLayer(st.arc, templateInfo.layers(k), ...
                templateInfo.(templateInfo.classes(k)).mask);
        end
        st.stages(end+1) = "templates";
    end
end

function st = residualStage(st, options)
% The series the noise model describes: with a Reference the residual
% obs - (Bias + ref.obs * Scale') (qc.residuals) with arc's layers,
% else the arc itself.
    if st.hasRef
        r = timeSeriesPreparation.qc.residuals(st.arc.obs, st.reference.obs, ...
            Bias = options.Bias, Scale = options.Scale);
        s = derive(st.arc, st.arc.t, r, "residual", struct("biasGiven", ~isempty(options.Bias), ...
            "scaleGiven", ~isempty(options.Scale)));
        for name = string(fieldnames(st.arc.layers))'
            s = addLayer(s, name, st.arc.layers.(name));
        end
        st.dg.residual = s;
    else
        s = st.arc;
    end
    st.series = s;
end

function st = noiseStage(st, cfg)
% CONCEPT 6.1 row 5: the noise model of the series.
    noiseCfg = cfg.noise;
    if isempty(noiseCfg.order)
        st.skipped = skip(st.skipped, "noise", "cfg.noise.order not stated");
    else
        seed = cfg.run.seed;
        sIn = st.series;
        [outs, st.cache] = cached(st.cache, "noise", 1, @() timeSeriesPreparation.noise(sIn, ...
            noiseCfg.order, Method = noiseCfg.method, AcvMaxLag = noiseCfg.maxLag, ...
            LjungBoxLags = noiseCfg.lags, WelchAverages = noiseCfg.welchAverages, Seed = seed), ...
            sIn, noiseCfg, seed);
        st.noiseModel = outs{1};
        st.dg.noise = st.noiseModel;
        st.stages(end+1) = "noise";
    end
end

function st = gateStage(st, cfg, options)
% CONCEPT 6.1 row 6: the minimum-data gate of the design.
    if isempty(options.Design)
        st.skipped = skip(st.skipped, "gate", "no Design");
    else
        st.dg.gate = timeSeriesPreparation.observability(st.arc, options.Design, ...
            RegressorNames = options.Names, MinWeightFraction = cfg.unc.minWeightFraction);
        st.stages(end+1) = "gate";
    end
end

function st = uncertaintyStages(st, cfg, options)
% CONCEPT 6.1 row 7: bootstrap and crossval on the series, removed and
% filled rows NaN. Their function handles cannot be hashed, so they are
% never cached.
    uncCfg = cfg.unc;
    x = st.series.obs;
    x(st.series.weights == 0 | st.series.filled, :) = NaN;
    if isempty(options.Statistic)
        st.skipped = skip(st.skipped, "bootstrap", "no Statistic");
    else
        [stat, bootInfo] = timeSeriesPreparation.bootstrap(x, options.Statistic, ...
            NBoot = uncCfg.nBoot, BlockLength = uncCfg.blockLength, Seed = cfg.run.seed, ...
            Level = uncCfg.level);
        st.dg.bootstrap = struct("stat", stat, "info", bootInfo);
        st.cache = uncached(st.cache, "bootstrap");
        st.stages(end+1) = "bootstrap";
    end
    if isempty(options.Loss)
        st.skipped = skip(st.skipped, "crossval", "no Loss");
    else
        [loss, crossvalInfo] = timeSeriesPreparation.crossval(x, options.Loss, ...
            Folds = uncCfg.folds);
        st.dg.crossval = struct("loss", loss, "info", crossvalInfo);
        st.cache = uncached(st.cache, "crossval");
        st.stages(end+1) = "crossval";
    end
end

function st = fillStage(st, cfg)
% CONCEPT 6.1 row 8: report the gaps, or fill them by collocation.
    fillCfg = cfg.fill;
    if fillCfg.method == "collocation" && isempty(st.noiseModel)
        st.skipped = skip(st.skipped, "fill", ...
            "collocation needs the noise stage (cfg.noise.order)");
    elseif fillCfg.method == "collocation" && st.hasRef
        st.skipped = skip(st.skipped, "fill", ...
            "the noise model is the residual's; filling arc " + ...
            "from it is fill's deferred method ""reference""");
    else
        [st.arc, st.dg.fill] = timeSeriesPreparation.fill(st.arc, Method = fillCfg.method, ...
            Model = st.noiseModel, MaxGapDuration = fillCfg.maxGap, Window = fillCfg.window);
        st.stages(end+1) = "fill";
    end
end

function st = correlationStageOfRun(st, cfg, options)
% CONCEPT 6.1 row 9: drivers and the pre-whitened correlation, cached as
% one unit (correlationStage).
    driversCfg = cfg.drivers;
    if isempty(options.Drivers)
        st.skipped = skip(st.skipped, "correlation", "no Drivers");
    elseif isempty(st.noiseModel)
        st.skipped = skip(st.skipped, "correlation", ...
            "pre-whitening needs the noise stage (cfg.noise.order)");
    elseif isempty(driversCfg.maxLag)
        st.skipped = skip(st.skipped, "correlation", "cfg.drivers.maxLag not stated");
    else
        seed = cfg.run.seed;
        uncCfg = cfg.unc;
        arc = st.arc;
        sIn = st.series;
        epochs = arc.t;
        series = options.Drivers;
        noiseModel = st.noiseModel;
        [outs, st.cache] = cached(st.cache, "correlation", 1, @() correlationStage(arc, sIn, ...
            series, noiseModel, driversCfg, uncCfg, seed), ...
            sIn, epochs, series, noiseModel, driversCfg, uncCfg, seed);
        st.correlation = outs{1};
        st.stages(end+1) = "correlation";
    end
end

function res = runResult(st, cfg)
% The result struct of one arc (CONCEPT 4), with the "run" provenance
% entry. configHash is a 32-bit seed (internal.stageSeed of the JSON of
% the settings), not the SHA-256 config.hash of a campaign manifest.
    st.dg.stages = st.stages;
    st.dg.skipped = st.skipped;
    st.dg.cache = st.cache.table;
    st.flags.weightFraction = mean(st.arc.weights);
    st.flags.nFilled = nnz(st.arc.filled);
    settings = toStruct(cfg);
    configSeed = string(lower(dec2hex(timeSeriesPreparation.internal.stageSeed( ...
        string(jsonencode(settings)), 0), 8)));
    arc = appendProvenance(st.arc, "run", struct("stages", st.stages, ...
        "skipped", st.skipped.stage', "cache", st.cache.table, "configHash", configSeed));

    res = struct("arc", arc, "reference", [], "diagnostics", st.dg, "correlation", [], ...
        "flags", st.flags, "config", settings, "provenance", arc.provenance);
    % Assigned after struct(), which would turn a cell or struct-array
    % value into a struct array of results.
    res.reference = st.reference;
    res.correlation = st.correlation;
end

% ------------------------------------------------------------------------
% campaign

function res = campaign(arcs, options)
% Campaign mode (X-15, CONCEPT 6.6 and 5.2; owner decisions 2026-09-26).
    nArcs = numel(arcs);
    for name = perArcOptions()
        v = options.(name);
        if (iscell(v) || (isa(v, "timeSeriesPreparation.Arc") && numel(v) > 1)) && numel(v) ~= nArcs
            error("timeSeriesPreparation:run:inputCount", ...
                "%s has %d entries for %d arcs; pass one per arc or one shared value.", ...
                name, numel(v), nArcs);
        end
    end
    cfg = options.Config;
    if isempty(cfg)
        cfg = timeSeriesPreparation.Config(arcs(1));
    end
    runCfg = cfg.run;
    timeSeriesPreparation.Arc.requireOneRelease(arcs, ...
        AllowMixedRelease = logical(runCfg.mixedRelease));
    outDir = string(runCfg.outDir);
    overwrite = logical(runCfg.overwrite);
    if outDir ~= "" && isfile(fullfile(outDir, "manifest.json")) && ~overwrite
        error("timeSeriesPreparation:run:fileExists", ...
            "%s already holds a campaign manifest; set cfg.run.overwrite or choose " + ...
            "another outDir.", outDir);
    end
    fmt = string(runCfg.format);
    if ~isscalar(fmt) || ~any(fmt == ["mat" "netcdf" "both"])
        error("timeSeriesPreparation:run:inputFormat", ...
            "cfg.run.format must be ""mat"", ""netcdf"" or ""both"".");
    end
    writeMat = fmt ~= "netcdf";
    writeNc = fmt ~= "mat";
    if outDir ~= "" && writeNc && string(cfg.export.creator) == ""
        error("timeSeriesPreparation:run:exportMetadata", ...
            "NetCDF export needs a creator; set cfg.export.creator (none is invented).");
    end

    results = cell(nArcs, 1);
    errs = cell(nArcs, 1);
    useParallel = logical(runCfg.parallel) && canUseParallelPool();
    if useParallel
        parfor k = 1:nArcs
            [results{k}, errs{k}] = tryArc(arcs(k), arcOptions(options, arcs(k), k));
        end
    else
        for k = 1:nArcs
            [results{k}, errs{k}] = tryArc(arcs(k), arcOptions(options, arcs(k), k));
        end
    end

    days = strings(nArcs, 1);
    mission = days;
    satellite = days;
    status = days;
    identifier = days;
    message = days;
    file = days;
    sha = days;
    ncFile = days;
    ncSha = days;
    provFile = days;
    provSha = days;
    written = strings(0, 1);
    for k = 1:nArcs
        arcK = arcs(k);
        days(k) = gpsDay(arcK.t);
        mission(k) = orUnknown(arcK.mission);
        satellite(k) = orUnknown(arcK.satellite);
        if ~isempty(errs{k})
            status(k) = "error";
            identifier(k) = string(errs{k}.identifier);
            message(k) = string(errs{k}.message);
            continue
        end
        status(k) = "ok";
        if outDir == ""
            continue
        end
        stem = strjoin([mission(k), satellite(k), extractBefore(days(k), 5), days(k)], "/");
        [stored, written] = storeDay(results{k}, outDir, stem, writeMat, writeNc, overwrite, ...
            written, cfg.export);
        status(k) = stored.status;
        identifier(k) = stored.identifier;
        message(k) = stored.message;
        file(k) = stored.file;
        sha(k) = stored.sha256;
        ncFile(k) = stored.netcdf;
        ncSha(k) = stored.netcdfSha256;
        provFile(k) = stored.prov;
        provSha(k) = stored.provSha256;
    end
    summary = table((1:nArcs)', days, mission, satellite, status, identifier, message, ...
        file, sha, ncFile, ncSha, 'VariableNames', ["index" "day" "mission" "satellite" "status" ...
        "identifier" "message" "file" "sha256" "netcdf" "netcdfSha256"]);

    manifest = [];
    if outDir ~= ""
        manifest = campaignManifest(arcs, summary, cfg, useParallel, provFile, provSha);
        if ~isfolder(outDir)
            mkdir(outDir);
        end
        fid = fopen(fullfile(outDir, "manifest.json"), "w", "n", "UTF-8");
        fwrite(fid, jsonencode(manifest, PrettyPrint = true), "char");
        fclose(fid);
    end
    res = struct("results", {results}, "summary", summary, "errors", {errs}, ...
        "manifest", manifest, "parallel", useParallel);
end

function [stored, written] = storeDay(result, outDir, stem, writeMat, writeNc, overwrite, ...
        written, exportMetadata)
% The files of one arc of a campaign below outDir: stem.mat and/or stem.nc
% with its sidecar stem.prov.jsonld. A file that exists (unless overwrite)
% or that this campaign wrote is not touched, and a failure while writing
% is kept: both give status "unsaved" with an identifier and a message.
% written lists the files this campaign wrote so far.
    stored = struct("status", "ok", "identifier", "", "message", "", "file", "", ...
        "sha256", "", "netcdf", "", "netcdfSha256", "", "prov", "", "provSha256", "");
    rels = strings(1, 0);
    if writeMat
        rels(end+1) = stem + ".mat";
    end
    if writeNc
        rels = [rels, stem + ".nc", stem + ".prov.jsonld"];
    end
    targets = fullfile(outDir, rels);
    clash = ismember(targets, written) | (isfile(targets) & ~overwrite);
    if any(clash)
        stored.status = "unsaved";
        stored.identifier = "timeSeriesPreparation:run:fileExists";
        stored.message = "the day file " + rels(find(clash, 1)) + " exists; set " + ...
            "cfg.run.overwrite (a file this campaign wrote is never overwritten)";
        return
    end
    try
        folder = fileparts(targets(1));
        if ~isfolder(folder)
            mkdir(folder);
        end
        if writeMat
            schemaVersion = timeSeriesPreparation.Arc.SchemaVersion; %#ok<NASGU> saved by name
            save(targets(1), "result", "schemaVersion", "-v7.3");
            written(end+1, 1) = targets(1);
            stored.file = rels(1);
            stored.sha256 = timeSeriesPreparation.internal.fileSha256(targets(1));
        end
        if writeNc
            nc = timeSeriesPreparation.exportNetcdf(targets(end - 1), result.arc, ...
                Residual = result.diagnostics.residual, Events = result.flags.events, ...
                Metadata = exportMetadata, Overwrite = overwrite);
            written = [written; targets(end - 1); targets(end)];
            stored.netcdf = rels(end - 1);
            stored.netcdfSha256 = nc.sha256;
            stored.prov = rels(end);
            stored.provSha256 = nc.provSha256;
        end
    catch err
        stored.status = "unsaved";
        stored.identifier = string(err.identifier);
        stored.message = string(err.message);
    end
end

function names = perArcOptions()
% Options that may carry one value per arc of a campaign.
    names = ["Reference" "Thrusters" "QualFlags" "Eclipse" "User" "Design"];
end

function o = arcOptions(options, arc, k)
% The options of arc k: its entry of each per-arc option, and the seed
% cfg.run.seed + k - 1.
    o = options;
    for name = perArcOptions()
        v = o.(name);
        if iscell(v)
            o.(name) = v{k};
        elseif isa(v, "timeSeriesPreparation.Arc") && numel(v) > 1
            o.(name) = v(k);
        end
    end
    c = o.Config;
    if isempty(c)
        c = timeSeriesPreparation.Config(arc);
    end
    o.Config = set(c, "run", "seed", c.run.seed + k - 1);
end

function [r, e] = tryArc(arc, o)
% One arc of a campaign; a refusal is kept, not raised.
    r = [];
    e = [];
    try
        r = runArc(arc, o);
    catch err
        e = err;
    end
end

function d = gpsDay(t)
% yyyy-mm-dd of the first epoch in GPS time (L1B files are GPS days). The
% whole seconds are taken in int64, so an epoch just before midnight is
% never rounded into the next day.
    if isempty(t)
        d = "undated";
        return
    end
    wholeSeconds = idivide(t(1), int64(1e9), "floor");
    g = datetime(2000, 1, 1, 12, 0, 0) + seconds(double(wholeSeconds));
    d = string(g, "yyyy-MM-dd");
end

function v = orUnknown(v)
    v = string(v);
    if v == ""
        v = "unknown";
    end
end

function m = campaignManifest(arcs, summary, cfg, useParallel, provFile, provSha)
% The per-campaign data-management record (CONCEPT 5.2): DataCite 4.7
% identification (X-18), PROV-style inputs, one entry per arc.
    nArcs = numel(arcs);
    dated = summary.day(summary.day ~= "undated");
    first = "";
    last = "";
    if ~isempty(dated)
        dated = sort(dated);                             % yyyy-mm-dd sorts as it counts
        first = dated(1);
        last = dated(end);
    end
    rows = cell(nArcs, 1);
    for k = 1:nArcs
        arcK = arcs(k);
        rows{k} = struct("index", k, "day", summary.day(k), "mission", summary.mission(k), ...
            "satellite", summary.satellite(k), "product", string(arcK.product), ...
            "release", string(arcK.release), "files", {cellstr(arcK.files(:)')}, ...
            "contentHash", timeSeriesPreparation.internal.contentHash(arcContent(arcK)), ...
            "file", summary.file(k), "sha256", summary.sha256(k), ...
            "netcdf", summary.netcdf(k), "netcdfSha256", summary.netcdfSha256(k), ...
            "prov", provFile(k), "provSha256", provSha(k), "status", summary.status(k), ...
            "identifier", summary.identifier(k), "message", summary.message(k));
    end
    campaignTitle = "timeSeriesPreparation campaign, " + first + " to " + last;
    m = struct("schemaVersion", "2", ...
        "title", campaignTitle, ...
        "software", struct("name", "timeSeriesPreparation", ...
            "version", timeSeriesPreparation.internal.toolboxVersion()), ...
        "created", string(datetime("now", "TimeZone", "UTC", ...
            "Format", "yyyy-MM-dd'T'HH:mm:ss'Z'")), ...
        "firstDay", first, "lastDay", last, ...
        "config", struct("hash", timeSeriesPreparation.internal.contentHash(toStruct(cfg)), ...
            "seed", cfg.run.seed, "parallel", useParallel), ...
        "datacite", datacite(cfg.export, campaignTitle, first, last), ...
        "arcs", vertcat(rows{:}));
end

function d = datacite(e, campaignTitle, first, last)
% The DataCite Metadata Schema 4.7 properties of the campaign (mandatory:
% identifier left to the publisher, creators, titles, publisher,
% publicationYear, resourceType; plus version, rights, formats, dates).
% Arrays are cells, so one element still encodes as a JSON array.
    creator = struct("name", string(e.creator), "nameType", "Personal");
    if string(e.creatorOrcid) ~= ""
        orcid = string(e.creatorOrcid);
        if ~startsWith(orcid, "https://")
            orcid = "https://orcid.org/" + orcid;
        end
        creator.nameIdentifiers = {struct("nameIdentifier", orcid, ...
            "nameIdentifierScheme", "ORCID", "schemeUri", "https://orcid.org")};
    end
    if string(e.institution) ~= ""
        creator.affiliation = {struct("name", string(e.institution))};
    end
    if string(e.title) ~= ""
        campaignTitle = string(e.title);
    end
    d = struct("creators", {{creator}}, ...
        "titles", {{struct("title", campaignTitle)}}, ...
        "publisher", struct("name", string(e.publisher)), ...
        "publicationYear", string(year(datetime("now", "TimeZone", "UTC"))), ...
        "types", struct("resourceTypeGeneral", "Dataset", ...
            "resourceType", "Prepared GRACE-FO instrument time series"), ...
        "version", timeSeriesPreparation.internal.toolboxVersion(), ...
        "rightsList", {{struct("rights", string(e.license), ...
            "rightsIdentifier", string(e.license), "rightsIdentifierScheme", "SPDX")}}, ...
        "formats", {{'application/x-matlab-data', 'application/x-netcdf', ...
            'application/ld+json'}}, ...
        "dates", {{struct("date", first + "/" + last, "dateType", "Collected")}});
end

function [outs, cache] = cached(cache, stage, nOut, compute, varargin)
% One cacheable stage (X-14): with cache.dir "" it only computes; otherwise
% its key is the SHA-256 of stage, toolbox version and the given inputs
% and settings, and internal.stageCache loads or computes and stores.
% varargin must hold every value that compute() reads: a value missing
% from it would let a changed input load a stale result.
    if cache.dir == ""
        outs = cell(1, nOut);
        [outs{:}] = compute();
        cache.table(end+1, :) = {stage, "", "off", "cfg.run.cacheDir is empty"};
        return
    end
    for k = 1:numel(varargin)
        if isa(varargin{k}, "timeSeriesPreparation.Arc")
            varargin{k} = arcContent(varargin{k});
        end
    end
    key = timeSeriesPreparation.internal.contentHash(stage, ...
        timeSeriesPreparation.internal.toolboxVersion(), varargin{:});
    [outs, status] = timeSeriesPreparation.internal.stageCache(cache.dir, stage, key, nOut, ...
        compute);
    reasons = dictionary(["hit" "miss" "rewritten" "unsaved"], ...
        ["loaded from " + stage + "/" + key + ".mat", "computed and stored", ...
        "unreadable file recomputed and stored", "computed; storing failed"]);
    cache.table(end+1, :) = {stage, key, status, reasons(status)};
end

function c = arcContent(arc)
% An Arc as the struct its cache key is built from: the content, without
% the provenance (it carries creation times). internal.contentHash is L0
% and refuses objects (CONCEPT 3.2).
    c = struct("class", "timeSeriesPreparation.Arc", "arcs", {cell(size(arc))});
    for k = 1:numel(arc)
        arcK = arc(k);
        c.arcs{k} = struct("t", arcK.t, "obs", arcK.obs, "names", arcK.names, ...
            "units", arcK.units, "weights", arcK.weights, "layers", arcK.layers, ...
            "filled", arcK.filled);
    end
end

function cache = uncached(cache, stage)
% bootstrap and crossval take a caller's function handle; its behaviour
% cannot be hashed, so they always compute (owner decision 2026-09-25).
    cache.table(end+1, :) = {string(stage), "", "not cached", "function-handle input"};
end

function res = correlationStage(arc, s, series, noiseModel, driversCfg, uncCfg, seed)
% drivers onto arc.t, then correlate: the correlation stage as one unit.
% driversCfg.maxLag is in samples.
    drv = timeSeriesPreparation.drivers(arc, series, Method = driversCfg.method, ...
        MaxGap = driversCfg.maxGap);
    res = timeSeriesPreparation.correlate(s, drv, noiseModel, driversCfg.maxLag, ...
        NBoot = uncCfg.nBoot, BlockLength = uncCfg.blockLength, Seed = seed, Level = uncCfg.level);
end

function v = orNaN(v)
% An empty Config value passed to mask as NaN. For SnrFraction NaN means
% no "snr" layer; for ThrMargin and EclipseMargin it means the margin
% derived from the CRN preset (mask's sentinels, see its OPTIONS).
    if isempty(v), v = NaN; end
end

function T = skip(T, stage, reason)
    T(end+1, :) = {string(stage), string(reason)};
end

function T = thrusterPriors(thr)
% The THR1B firings (records with a positive on_time_*) as qc.eventTable
% rows, source "THR1B", from the record epoch to the end of the longest
% on-time; the empty table without Thrusters.
    T = timeSeriesPreparation.qc.eventTable();
    if isempty(thr), return, end
    on = startsWith(thr.names, "on_time_");
    onTime = thr.obs(:, on) / 1000;
    fired = any(onTime > 0, 2);
    n = nnz(fired);
    firedUtc = timeSeriesPreparation.gpsnsToUtc(thr.t(fired));
    T = timeSeriesPreparation.qc.eventTable(firedUtc, ...
        firedUtc + seconds(max(onTime(fired, :), [], 2)), ...
        repmat("impulse", n, 1), repmat("all", n, 1), NaN(n, 1), NaN(n, 1), ...
        repmat("THR1B", n, 1), ones(n, 1));
end

% ------------------------------------------------------------------------
function m = hampelFloor(q)
% qc.hampelMinSigma, 0 for a Config saved before 2.2.0 that lacks it.
    m = 0;
    if isfield(q, "hampelMinSigma") && ~isempty(q.hampelMinSigma)
        m = q.hampelMinSigma;
    end
end

function data = dataArguments(data)
% The data this function takes by name: what is no option (options standard, section 2).
arguments
    data.Config timeSeriesPreparation.Config {mustBeScalarOrEmpty} = timeSeriesPreparation.Config.empty
    data.Reference = timeSeriesPreparation.Arc.empty
    data.QualFlags = []
    data.Thrusters = []
    data.Eclipse = []
    data.Events = []
    data.Soe = []
    data.User = []
    data.Design = []
    data.Statistic {mustBeScalarOrEmpty} = []
    data.Loss {mustBeScalarOrEmpty} = []
    data.Drivers struct = struct([])
end
end
