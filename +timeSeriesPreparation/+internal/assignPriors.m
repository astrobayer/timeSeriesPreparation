function [source, confidence, matched] = assignPriors(tEvent, confidence, priors, windowSeconds)
%ASSIGNPRIORS  Give each event the source of the nearest prior within a window (qc detectors).
%
%   SYNTAX
%     [source, confidence, matched] = timeSeriesPreparation.internal.assignPriors(tEvent, confidence, priors, windowSeconds)
%
%   DESCRIPTION
%     The assignment loop shared by qc.detectImpulses, qc.detectJumps and
%     qc.detectTemplates, moved here in 2.3.0 with its expressions
%     unchanged. For each event, the prior whose tStart is nearest to
%     tEvent (the first on a tie, as min returns it) is taken when it
%     lies within windowSeconds: the event gets the prior's source and
%     confidence 1, and the prior is marked matched. Other events keep
%     source "unassigned" and the confidence the caller computed.
%
%   INPUTS
%     tEvent         (N,1) datetime   -   UTC epoch of each event that is
%                                         compared with the priors.
%     confidence     (N,1) double     -   The caller's confidence per
%                                         event, in [0, 1].
%     priors         (P,8) table      -   qc.eventTable of priors.
%     windowSeconds  (1,1) double     s   Assignment window.
%
%   OUTPUTS
%     source      (N,1) string    -   Source per event.
%     confidence  (N,1) double    -   1 for assigned events, else as
%                                     given.
%     matched     (P,1) logical   -   True for priors assigned to an
%                                     event.
%
%   ACCURACY
%     Exact: comparisons of seconds(tStart - tEvent) with the window.
%
%   ERRORS
%     (none)
%
%   EXAMPLE
%     % Called by the qc detectors.
%     % [source, conf] = timeSeriesPreparation.internal.assignPriors(tS, conf, priors, options.PriorWindow_s);
%
%   LIMITATIONS
%     O(N P). Two events may take the same prior.
%
%   REFERENCES
%     (none)
%
%   See also timeSeriesPreparation.qc.eventTable.
%
%   ---------------------------------------------------------------------
%   timeSeriesPreparation v4.0.0 | 2026-12-05 14:00 (CET, UTC+01:00) | Matthias Weigelt with the help of Claude Code (Anthropic)

n = numel(tEvent);
source = repmat("unassigned", n, 1);
matched = false(height(priors), 1);
for e = 1:n
    dt = abs(seconds(priors.tStart - tEvent(e)));
    [dmin, p] = min(dt);
    if ~isempty(dmin) && dmin <= windowSeconds
        source(e) = priors.source(p); confidence(e) = 1; matched(p) = true;
    end
end
end
