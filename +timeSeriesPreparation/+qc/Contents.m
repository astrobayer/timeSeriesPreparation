% timeSeriesPreparation.qc - residual quality control
% NonGravForces.qc 0.12.0 (3cc0123), ported to this toolbox
%
%   Base MATLAB only. Call as timeSeriesPreparation.qc.<name>. Errors are
%   timeSeriesPreparation:<name>:<mnemonic>. The numbers of the six ported
%   units equal the port's (tests/TestQcEquivalence); templateBank and
%   detectTemplates are new (tests/TestTemplates).
%
%   Time: the qc units take absolute time as a datetime with TimeZone
%   "UTC" (Epoch, epoch, and the tStart/tEnd of qc.eventTable), not as the
%   toolbox's int64 GPS nanoseconds (Arc.t), because the ported units and
%   the event lists they assign (THR1B firings, eclipses) are in UTC
%   calendar time. Convert an Arc's epochs with
%   timeSeriesPreparation.gpsnsToUtc(arc.t), and back with
%   timeSeriesPreparation.utcToGpsns.
%
%   Ticket ids in comments (X-, N-, R-, P-) name the work packages and
%   review findings of docs/CONCEPT.md section 10.1 and the CHANGELOG; the
%   reason is always given in words beside them.
%
%   residuals            - Residuals measured - modelled with preliminary calibration, optionally whitened
%   hampel               - Robust point-outlier detector (moving median + MAD)
%   detectImpulses       - Matched filter on a known pulse template, with impulse priors (THR1B)
%   detectJumps          - Piecewise-constant/linear change-point detection (PELT + BIC)
%   eventTable           - Canonical event table constructor and schema
%   screen               - Orchestrator: residuals -> outliers -> impulses -> jumps -> mask
%   templateBank         - Empirical spike templates of the ACT1B residual (thruster; C, D)
%   detectTemplates      - 3-axis matched filter on the template bank, one mask per template class
