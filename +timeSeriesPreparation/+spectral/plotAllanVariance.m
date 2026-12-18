function h = plotAllanVariance(tau, adev, info, varargin)
%PLOTALLANVARIANCE  Draw Allan deviation on log-log axes with its shaded confidence band.
%
%   SYNTAX
%     h = timeSeriesPreparation.spectral.plotAllanVariance(tau, adev, info)
%     h = timeSeriesPreparation.spectral.plotAllanVariance(tau, adev, info, Level = 0.95, Axes = ax)
%
%   DESCRIPTION
%     The drawing half of sigtools' allanVariance (its former doPlot), split
%     off so that numbers never require a figure (owner decision
%     2026-09-23, X-02). Each column of adev is one line over tau, in
%     log-log axes, with the band between info.adevLow and info.adevHigh
%     shaded. The figure is the one v1.3.1 drew. Level only labels the
%     title; by default it is info.level, the level allanVariance computed
%     the bounds with.
%
%   INPUTS
%     tau   (K,1) double   s      From allanVariance.
%     adev  (K,P) double   unit   From allanVariance.
%     info  (1,1) struct   -      From allanVariance; adevLow, adevHigh
%                                 and (if present) level are used.
%
%   OPTIONS
%     Level    (1,1) double   [[]]      Confidence level of the bounds, in
%                                       (0,1), for the title; [] =
%                                       info.level, or 0.6827 if info has
%                                       no level field (before 2.3.0).
%     Axes     (1,1) handle   [[]]      Target axes; [] = a new figure.
%     CiLevel  (1,1) double   [[]]      (deprecated in 2.3.0, removed in
%                                       3.0.0) - old name of Level.
%
%   OUTPUTS
%     h  (1,1) struct   -   Graphics handles: figure, axes, lines (P,1),
%                           bands (P,1).
%
%   ACCURACY
%     Not applicable, because the function draws and computes nothing.
%
%   ERRORS
%     Input:
%       timeSeriesPreparation:plotAllanVariance:sizeMismatch - adev,
%           info.adevLow or info.adevHigh is not numel(tau) x P.
%       Inputs outside their domain are refused by the arguments block with
%       a MATLAB: identifier.
%     Options:
%       timeSeriesPreparation:plotAllanVariance:aliasConflict - Level and
%           its deprecated alias CiLevel were both given, with different
%           values.
%
%   EXAMPLE
%     % White noise, the default 1-sigma band.
%     x = randn(RandStream("twister", "Seed", 1), 10000, 1);
%     [tau, ~, adev, info] = timeSeriesPreparation.spectral.allanVariance(x, 10);
%     h = timeSeriesPreparation.spectral.plotAllanVariance(tau, adev, info);
%     close(h.figure);
%
%   LIMITATIONS
%     Draws what it is given; it cannot check that an explicit Level
%     matches the bounds.
%
%   REFERENCES
%     sigtools v1.3.1 allanVariance (the archive, in docs/dev/inputs to 3.0.1), its doPlot branch.
%
%   See also timeSeriesPreparation.spectral.allanVariance, timeSeriesPreparation.spectral.plotPowerSpectrum.
%
%   ---------------------------------------------------------------------
%   timeSeriesPreparation v4.0.0 | 2026-12-05 14:00 (CET, UTC+01:00) | Matthias Weigelt with the help of Claude Code (Anthropic)

    arguments
        tau (:,1) double
        adev double
        info (1,1) struct
    end
    arguments (Repeating)
        varargin
    end
    [options, dataPairs] = timeSeriesPreparation.internal.optionsEntry( ...
        "plotAllanVariance", ["Axes"], varargin);
    data = dataArguments(dataPairs{:});
    level = resolveRenamedOption(options.Level, [], options.CiLevel, "Level", "CiLevel", ...
        "timeSeriesPreparation:plotAllanVariance:aliasConflict");
    if isempty(level)
        if isfield(info, "level")
            level = info.level;
        else
            level = 0.6827;                 % allanVariance's default, 1 sigma
        end
    end

    nTau = numel(tau);
    P = size(adev, 2);
    if size(adev, 1) ~= nTau || ~isfield(info, "adevLow") || ~isfield(info, "adevHigh") ...
            || ~isequal(size(info.adevLow), [nTau P]) || ~isequal(size(info.adevHigh), [nTau P])
        error("timeSeriesPreparation:plotAllanVariance:sizeMismatch", ...
            "adev, info.adevLow and info.adevHigh must be %d x P (numel(tau) rows).", nTau);
    end

    if isempty(data.Axes)
        h.figure = figure;
        h.axes = axes("Parent", h.figure);
    else
        h.axes = data.Axes;
        h.figure = ancestor(h.axes, "figure");
    end
    ax = h.axes;
    hold(ax, "on"); grid(ax, "on");
    colors = lines(P);
    h.lines = gobjects(P, 1);
    h.bands = gobjects(P, 1);
    for p = 1:P
        fillX = [tau; flipud(tau)];
        fillY = [info.adevLow(:, p); flipud(info.adevHigh(:, p))];
        h.bands(p) = fill(ax, fillX, fillY, colors(p, :), 'FaceAlpha', 0.15, ...
            'EdgeColor', 'none', 'HandleVisibility', 'off');
        h.lines(p) = loglog(ax, tau, adev(:, p), 'LineWidth', 1.5, 'Color', colors(p, :));
    end
    set(ax, 'XScale', 'log', 'YScale', 'log');
    xlabel(ax, '\tau [s]');
    ylabel(ax, '\sigma_y(\tau)');
    title(ax, sprintf('Allan Deviation (%.0f%% CI shaded)', 100*level));
    if P > 1
        legend(ax, arrayfun(@(p) sprintf('col %d', p), 1:P, 'UniformOutput', false), ...
               'Location', 'best');
    end
    hold(ax, "off");
end

function value = resolveRenamedOption(newValue, newDefault, oldValue, newName, oldName, identifier)
% Short name for the shared alias rule internal.resolveRenamedOption.
    value = timeSeriesPreparation.internal.resolveRenamedOption(newValue, newDefault, ...
        oldValue, newName, oldName, identifier);
end

function data = dataArguments(data)
% The data this function takes by name: what is no option (options standard, section 2).
arguments
    data.Axes = []
end
end
