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

**Status: release 2.2.1 (the fixes of the numerics review of 2.1.0, the gate refuses excluded test files; the pool holds the data as downloaded, archives not unpacked; nothing downloads; pull requests run the fast tier on committed excerpts).** Skeleton and CI (X-00b), sigtools v1.3.1
as `+spectral` / `+tsmodels` (X-01, conventions X-02), `Arc` and `Config`
(X-03), the exact ATBD CRN kernel and its output-epoch application (X-04),
masks and the residual quality control ported from NonGravForces (X-05),
alignment (X-06), bootstrap, cross-validation, observability and noise
models (X-07), gaps (X-08) and driver correlation (X-09). The defect
catalogue D-9 is tested on its real days. `run` chains the stages on one
arc as each one's input is given, and a real day against ITSG meets the
V-4 thresholds (X-10). Release 1.1.0 adds the stage cache (X-14), the
faster QC (X-16) and campaign mode: an Arc array through `run`, with
per-day files and a JSON manifest (X-15). Release 1.2.0 adds the QC
template bank (X-17) and the CF-1.12/ACDD-1.3 NetCDF export with PROV-O
provenance, DataCite fields in the manifest and a versioned Arc schema
(X-18). Release 1.3.0 adds `report` (figures, a self-contained HTML
page per day and a campaign index; X-11) and verifies the CRN preset against
GRACE-FO Level-1A: CRN(ACT1A) reproduces ACT1B to 2.5e-5 relative rms or
better per axis (X-12). Release 1.4.0 supports classic GRACE L1B (X-13):
units and `qualflg` meanings from the GRACE handbook (via gracefoReading),
the ACC1B fill-flag preset, and a classic A/B day through `run`.
Release 1.5.0 gives GRACE-FO's hybrid ACH1B the ACT1B preset, which its
header supports in full (X-19).
Release 1.5.1 holds the Q12 PSD → ACV agreement to the exact AR(1)
autocovariance, so it passes with lsqvce v7.0.1 (and v6.1.3).
Release 1.5.2 reads the data pool root of the real-data tests as `DATAPOOL`,
then `READING_DATA_POOL` (the owner's data pool rule).
Release 1.6.0 lists the files the real-data tests read from the pool in
`tests/data/SOURCES.json`, which toolboxInstaller's *Get test data* reads,
and `TestDataSources` checks it against the tests.
Release 1.7.0 adds `setupTimeSeriesPreparation(Save = ...)`, default
`true`: the path is written with `savepath` (a failure is a warning), for
toolboxInstaller's "Save path (savepath)" option.
Release 1.8.0 follows the data pool convention (`docs/DATA_POOL.md`): the
pool is `DataPool`, `DATAPOOL` or the preference `astrobayer/dataPool`, and
`setupTimeSeriesPreparation` downloads the test data by default
(`TestData = false` turns it off).
Release 2.0.0 downloads nothing: you place the data in the pool yourself,
and `setupTimeSeriesPreparation` prints, per product, whether it is there and
where it goes (`docs/DATA_POOL.md` section 6, which points to the owners,
gracefoReading and NonGravForces). Its `TestData`, `Sources` and
`Downloader` options are gone. Only the `realdata` tests read the pool; the
tests of every pull request read small committed excerpts
(`tests/data/excerpts`, 3.8 MB), and the speed and realdata tiers run when
started by hand.
Release 2.0.2 reads the pool only from `DataPool`, `DATAPOOL` or the
preference `astrobayer/dataPool` (`READING_DATA_POOL` and the 1.7.0 folders
are no longer read), and CI uses ci-actions v1.6.0.
Release 2.1.0 expects the pool as downloaded (`docs/DATA_POOL.md` sections 2
and 3): the GRACE-FO and GRACE Level-1A/1B days stay the daily archives in
their year folder, and the realdata tests read them through
`gracefoReading.poolFiles` (gracefoReading 2.2.0 or later); unpacked day
folders are not read.
Changes: `CHANGELOG.md`.

```matlab
setupTimeSeriesPreparation(DataPool = "E:\DATAPOOL");  % path saved, pool set and checked; nothing downloaded
[t, a, aux] = gracefoReading.readL1b(file, 'TimeFormat', "gpsns");
arc = timeSeriesPreparation.Arc(t, a, aux, Columns = ["lin_accl_x" "lin_accl_y" "lin_accl_z"]);
arc = timeSeriesPreparation.mask(arc, QualFlags = aux);  % header-defined qualflg layers, preset per product
k = timeSeriesPreparation.crnKernel("ACC");             % ATBD App. B, as printed
acc = timeSeriesPreparation.crnApply(arc10Hz, k, OutputEpochs = t1Hz);  % only at output epochs
mod = timeSeriesPreparation.align(acc, model);          % model onto the epochs, units checked
rep = timeSeriesPreparation.checkAlignment(acc, model); % lag over +/-60 s, reported, never shifted
res = timeSeriesPreparation.run(arc, Reference = model, QualFlags = aux);  % every stage whose input is given
spec = timeSeriesPreparation.spectral.powerSpectrum(1, arc.obs(:, 1));  % sigtools, 1 Hz
timeSeriesPreparation.spectral.plotPowerSpectrum(spec);
sigtoolsDemo                               % the sigtools demos
timeSeriesPreparationCiGate();             % the MATLAB gate, as CI runs it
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
