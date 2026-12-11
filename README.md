# timeSeriesPreparation

Physics-free preparation and analysis of GRACE and GRACE-FO time series in
MATLAB, shared by NonGravForces (accelerometer calibration) and
rangingPreparation (LRI/KBR):
- the `Arc` container;
- the exact CRN filter;
- masks from quality flags, thrusters and official event lists;
- quality control, alignment and gap handling;
- noise models (including sigtools v1.3.1);
- bootstrap and cross-validation;
- correlation analysis.

**Status: release 3.0.0** (one setup and one test entry point, as in every
astrobayer toolbox; absolute paths, nothing looked up).
Besides the list above it holds `run` on one arc or a campaign (an Arc
array), the stage cache, the NetCDF export and `report`, for GRACE-FO and
classic GRACE L1B; open work is in `HANDOVER.md`. Changes, release by
release: `CHANGELOG.md`.

```matlab
setup_timeSeriesPreparation();             % path saved; data instructions printed; nothing downloaded
setup_timeSeriesPreparation(DataPool = "E:\DATAPOOL");  % ... and that folder inspected (never stored)

% One 1 Hz ACT1B day through run. file: an ACT1B file; refArc: a reference
% Arc (a model, a second instrument) on the same columns and units.
[t, a, aux] = gracefoReading.readL1b(file, 'TimeFormat', "gpsns");
arc = timeSeriesPreparation.Arc(t, a, aux, Columns = ["lin_accl_x" "lin_accl_y" "lin_accl_z"]);
res = timeSeriesPreparation.run(arc, Reference = refArc, QualFlags = aux);  % run masks arc itself
masked = timeSeriesPreparation.mask(arc, QualFlags = aux);  % or the mask stage alone (on the unmasked arc)

% The CRN filter on 10 Hz input. arc10Hz: an ACC1A-like Arc on a 0.1 s grid;
% t1Hz: the int64 GPS-ns output epochs on that grid.
k = timeSeriesPreparation.crnKernel("ACC");             % ATBD App. B, as printed
acc = timeSeriesPreparation.crnApply(arc10Hz, k, OutputEpochs = t1Hz);  % only at output epochs
refOnAcc = timeSeriesPreparation.align(acc, refArc);     % the reference onto acc's epochs, units checked
rep = timeSeriesPreparation.checkAlignment(acc, refArc); % lag over +/-60 s, reported, never shifted

spec = timeSeriesPreparation.spectral.powerSpectrum(1, arc.obs(:, 1));  % sigtools, 1 Hz
timeSeriesPreparation.spectral.plotPowerSpectrum(spec);
sigtoolsDemo                               % the sigtools demos
runTest_timeSeriesPreparation();           % the fast tests, as a pull request runs them
runTest_timeSeriesPreparation("deep", DataPool = "E:\DATAPOOL");  % every test, the full data
```

| what | where |
|---|---|
| design and design decisions | [`docs/CONCEPT.md`](docs/CONCEPT.md) |
| order of work and every procedure | [`docs/GUIDE.md`](docs/GUIDE.md) |
| status, obligations, repository decisions | [`HANDOVER.md`](HANDOVER.md) |
| archived inputs (not authoritative) | [`docs/inputs/README.md`](docs/inputs/README.md) |
| error identifiers (generated) | [`docs/errorIdentifiers.md`](docs/errorIdentifiers.md) |
| reference pages (generated) | [`html/index.html`](html/index.html) |

Depends on gracefoReading (optional, for the L1B-specific functions;
1.3.0 or later for classic GRACE arcs, whose units and flag meanings it
supplies).
Licence: MIT.
