function front = optionsFront()
%OPTIONSFRONT  The toolbox's options front, for the carried tests.
%
%   DESCRIPTION
%     For tOptionsEngine and tOptionsConformance: front.fn, front.engine (the
%     copy of the engine), front.prefix.
%
%   ---------------------------------------------------------------------
%   timeSeriesPreparation v4.0.0 | 2026-12-18 23:10 (CET, UTC+01:00) | Matthias Weigelt with the help of Claude Code (Anthropic)
root = fileparts(fileparts(mfilename('fullpath')));
front.fn = @timeSeriesPreparation.optionSet;
front.engine = string(fullfile(root, '+timeSeriesPreparation', 'private', 'optionsEngine.m'));
front.prefix = "timeSeriesPreparation";
end
