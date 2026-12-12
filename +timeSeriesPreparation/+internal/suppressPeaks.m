function peaks = suppressPeaks(strength, threshold, L, isEvent)
%SUPPRESSPEAKS  Greedy peak picking: the strongest sample at or above a threshold claims L-1 samples on each side.
%
%   SYNTAX
%     peaks = timeSeriesPreparation.internal.suppressPeaks(strength, threshold, L, isEvent)
%
%   DESCRIPTION
%     The peak suppression shared by qc.detectImpulses and
%     qc.detectTemplates, moved here in 2.3.0 with its expressions
%     unchanged. The candidates are the samples with strength >=
%     threshold, visited from the strongest down (sort, "descend"). A
%     candidate not yet claimed claims the samples q-L+1..q+L-1 and is a
%     peak when isEvent(q) is true; a claimed candidate is skipped. So a
%     candidate with isEvent false (detectTemplates: an inverted shape)
%     is no peak but still blocks its neighbourhood.
%
%   INPUTS
%     strength   (K,1) double    -   Non-negative detection strength,
%                                    e.g. |score|.
%     threshold  (1,1) double    -   Candidate threshold on strength.
%     L          (1,1) double    -   Template length in samples.
%     isEvent    (K,1) logical   -   Whether a peak at a sample counts as
%                                    an event.
%
%   OUTPUTS
%     peaks  (P,1) double   -   Sample indices of the peaks, in the order
%                               found (strongest first).
%
%   ACCURACY
%     Exact: comparisons only.
%
%   ERRORS
%     (none)
%
%   EXAMPLE
%     % Called by the qc detectors.
%     % q = timeSeriesPreparation.internal.suppressPeaks(abs(score), 5, numel(h), true(size(score)));
%
%   LIMITATIONS
%     Ties in strength keep sort's order (stable, lowest index first).
%
%   REFERENCES
%     (none)
%
%   See also timeSeriesPreparation.qc.detectImpulses, timeSeriesPreparation.qc.detectTemplates.
%
%   ---------------------------------------------------------------------
%   timeSeriesPreparation v3.0.1 | 2026-12-05 14:00 (CET, UTC+01:00) | Matthias Weigelt with the help of Claude Code (Anthropic)

K = numel(strength);
cand = find(strength >= threshold);
[~, order] = sort(strength(cand), 'descend'); cand = cand(order);
taken = false(K, 1);
peak = false(numel(cand), 1);
for k = 1:numel(cand)
    q = cand(k);
    if taken(q), continue; end
    taken(max(1, q - L + 1):min(K, q + L - 1)) = true;
    peak(k) = isEvent(q);
end
peaks = cand(peak);
end
