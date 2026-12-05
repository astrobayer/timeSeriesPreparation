function T = eventTable(varargin)
%EVENTTABLE  Canonical event table (schema authority) for quality-control results.
%
%   SYNTAX
%     T = timeSeriesPreparation.qc.eventTable()
%     T = timeSeriesPreparation.qc.eventTable(tStart, tEnd, class, axis, amplitude, sigma, source, confidence)
%
%   DESCRIPTION
%     Every detector returns this table, so the mask builder and the
%     calibration read one schema. Without arguments it returns the empty
%     table (the schema); that zero-argument form is why the inputs come
%     through varargin and are checked here, not in an arguments block.
%     Event classes and their downstream use: "outlier" (isolated
%     samples, masked), "impulse" (CRN-shaped pulse, masked, assigned to
%     THR1B or a twang), "jump" (step in level or slope, a Heaviside
%     column in the calibration, never masked). The event class is not
%     the template class of qc.detectTemplates ("thruster"). An
%     amplitude and sigma of NaN mean not estimated, which is what a THR1B
%     firing carries; confidence is a probability and never NaN. Ported
%     from NonGravForces.qc 0.12.0; the time check is new in 2.3.0.
%
%   INPUTS
%     tStart      (N,1) datetime   -   UTC (TimeZone "UTC"), first
%                                      affected sample.
%     tEnd        (N,1) datetime   -   UTC, last affected sample, >=
%                                      tStart (tStart for a point).
%     class       (N,1) string     -   Event class: "outlier", "impulse"
%                                      or "jump".
%     axis        (N,1) string     -   "x", "y", "z" or "all".
%     amplitude   (N,1) double     -   Estimated size (step size for
%                                      jumps), units of the data; NaN =
%                                      not estimated.
%     sigma       (N,1) double     -   1-sigma of amplitude, >= 0; NaN
%                                      with the amplitude. Not the noise
%                                      scale of the detectors (their
%                                      info.noiseSigma).
%     source      (N,1) string     -   "THR1B", "MAS1B", "eclipse",
%                                      "heater", "magnetorquer" or
%                                      "unassigned".
%     confidence  (N,1) double     -   In [0, 1], finite.
%
%   OUTPUTS
%     T  (N,8) table   -   Variables tStart, tEnd, class, axis, amplitude,
%                          sigma, source, confidence, in that order.
%
%   ACCURACY
%     Not applicable, because the function computes no number; values are
%     stored as given.
%
%   ERRORS
%     Input:
%       timeSeriesPreparation:eventTable:inputArity - not 0 or 8 arguments.
%       timeSeriesPreparation:eventTable:inputLength - columns of different
%           length.
%       timeSeriesPreparation:eventTable:inputTime - tStart or tEnd is not
%           a datetime with TimeZone "UTC", or tEnd is before tStart.
%       timeSeriesPreparation:eventTable:inputClass - class, axis or source
%           outside its set; also (identifier kept from the port) sigma
%           negative or confidence outside [0, 1].
%       timeSeriesPreparation:eventTable:numericNaN - amplitude or sigma
%           Inf, or confidence NaN or Inf (identifier kept from the
%           port).
%
%   EXAMPLE
%     % A jump and an outlier.
%     t = datetime(2020, 1, 1, "TimeZone", "UTC") + seconds([10; 20]);
%     T = timeSeriesPreparation.qc.eventTable(t, t, ["outlier"; "jump"], ["x"; "all"], [1e-8; 2e-9], [1e-9; 1e-9], ["unassigned"; "eclipse"], [0.9; 0.5]);
%
%   LIMITATIONS
%     The source set is closed; a new source is a schema change.
%
%   REFERENCES
%     NonGravForces.qc 0.12.0 (3cc0123).
%
%   See also timeSeriesPreparation.qc.screen, timeSeriesPreparation.qc.hampel, timeSeriesPreparation.qc.detectImpulses, timeSeriesPreparation.qc.detectJumps.
%
%   ---------------------------------------------------------------------
%   timeSeriesPreparation v2.3.1 | 2026-12-05 14:00 (CET, UTC+01:00) | Matthias Weigelt with the help of Claude Code (Anthropic)

columnNames = {'tStart','tEnd','class','axis','amplitude','sigma','source','confidence'};
if nargin == 0
    T = table(datetime.empty(0,1), datetime.empty(0,1), string.empty(0,1), string.empty(0,1), ...
        zeros(0,1), zeros(0,1), string.empty(0,1), zeros(0,1), 'VariableNames', columnNames);
    T.tStart.TimeZone = 'UTC'; T.tEnd.TimeZone = 'UTC';
    return
end
if nargin ~= 8
    error("timeSeriesPreparation:eventTable:inputArity", ...
        "expects 0 or 8 arguments -> got %d", nargin);
end
[tStart, tEnd, eventClass, axisName, amplitude, sigma, source, confidence] = varargin{:};
eventClass = string(eventClass(:)); axisName = string(axisName(:)); source = string(source(:));
tStart = tStart(:); tEnd = tEnd(:);
amplitude = double(amplitude(:)); sigma = double(sigma(:)); confidence = double(confidence(:));
n = numel(tStart);
lengths = [numel(tEnd) numel(eventClass) numel(axisName) numel(amplitude) numel(sigma) ...
    numel(source) numel(confidence)];
if any(lengths ~= n)
    error("timeSeriesPreparation:eventTable:inputLength", ...
        "all eight columns must have %d elements -> check the inputs", n);
end
if ~isdatetime(tStart) || ~isdatetime(tEnd) || ~strcmp(tStart.TimeZone, 'UTC') ...
        || ~strcmp(tEnd.TimeZone, 'UTC')
    error("timeSeriesPreparation:eventTable:inputTime", ...
        "tStart and tEnd must be datetimes with TimeZone UTC " + ...
        "-> convert GPS ns with timeSeriesPreparation.gpsnsToUtc");
end
if any(tEnd < tStart)
    error("timeSeriesPreparation:eventTable:inputTime", ...
        "tEnd must not be before tStart -> got tEnd < tStart in row %d", find(tEnd < tStart, 1));
end
eventClasses = ["outlier","impulse","jump"];
if ~all(ismember(eventClass, eventClasses))
    error("timeSeriesPreparation:eventTable:inputClass", ...
        "class must be outlier|impulse|jump -> got '%s'", ...
        eventClass(find(~ismember(eventClass, eventClasses), 1)));
end
if ~all(ismember(axisName, ["x","y","z","all"]))
    error("timeSeriesPreparation:eventTable:inputClass", ...
        "axis must be x|y|z|all -> check the axis column");
end
if ~all(ismember(source, ["THR1B","MAS1B","eclipse","heater","magnetorquer","unassigned"]))
    error("timeSeriesPreparation:eventTable:inputClass", ...
        "source not in the admissible set -> use unassigned if unknown");
end
% amplitude and sigma may be NaN, meaning NOT ESTIMATED: io.readTHR1B writes exactly that for a
% thruster firing, whose epoch is certain while its size can only come from the accelerometer.
% Inf is never meaningful. confidence is a probability, so a NaN there is a defect; it must be
% refused explicitly, because every comparison with NaN is false and the [0,1] test below would
% let it pass.
if any(isinf(amplitude)) || any(isinf(sigma))
    error("timeSeriesPreparation:eventTable:numericNaN", ...
        "amplitude and sigma must be finite or NaN (not estimated) -> got an Inf");
end
if any(~isfinite(confidence))
    error("timeSeriesPreparation:eventTable:numericNaN", ...
        "confidence must be a finite probability in [0,1] -> got NaN or Inf");
end
if any(sigma < 0)
    error("timeSeriesPreparation:eventTable:inputClass", ...
        "sigma must be >= 0 -> got %g", min(sigma));
end
if any(confidence < 0 | confidence > 1)
    error("timeSeriesPreparation:eventTable:inputClass", ...
        "confidence must be in [0,1] -> clip or rescale");
end
T = table(tStart, tEnd, eventClass, axisName, amplitude, sigma, source, confidence, ...
    'VariableNames', columnNames);
end
