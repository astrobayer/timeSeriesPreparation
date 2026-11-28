# The data pool: how and where every toolbox stores its data

Sections 1-5 are the owner's data pool convention of 2026-11-28, copied verbatim
from toolboxInstaller `DATA_POOL_CONVENTION.md` (the same text in every toolbox
repository); section 6 is this toolbox's own.

## 1. One root

All data of all toolboxes live below one folder, the **pool**. Each product is stored
once, in one folder, whichever toolbox fetched it or reads it.

Every toolbox resolves the pool the same way, in this order:

1. the `DataPool` argument of the call or setup, if given;
2. the environment variable **`DATAPOOL`**;
3. the MATLAB preference **`astrobayer/dataPool`**, which every setup writes when it is
   given `DataPool`;
4. otherwise an error with an identifier, saying how to set it.

`READING_DATA_POOL`, `ORBITINTEGRATION_DATAPOOL`, the hard-coded `E:\DATAPOOL` and the
per-toolbox preferences (`referenceSystem/dataFolder`, `shAnalysis/dataFolder`,
`geoMap/DataFolder`) are read for one release as fallbacks, with a warning naming the
replacement, and then removed.

Set the pool once, either with a system environment variable (Windows:
`setx DATAPOOL E:\DATAPOOL`) or by passing `DataPool=...` to any one setup.

## 2. One folder per product

A product folder is named after the **product**, never after a toolbox. Inside it, a
time series is split by release, then year, then day or month where it has them:

    <pool>/<Mission or source>/<Product>/<Release>/<yyyy>/[<yyyy-mm-dd> | <yyyy-mm>]/

Upstream file names are kept unchanged. Compressed files stay compressed when the
readers can read them (`.gz`); archives (`.tgz`, `.zip`) are unpacked into the folder
of their day or product, and the archive is not kept.

## 3. The product folders

| Folder below the pool | Content | Owner (fetches it) | Also read by |
|---|---|---|---|
| `EOP/` | IERS EOP 20 C04, finals2000A | referenceSystem (`downloadEop`) | NonGravForces, orbitintegration |
| `SPICE/` | NAIF kernels: de440s, de440, pck, moon, sb441, **gm_de440.tpc, de421.bsp** | referenceSystem (`downloadKernels`) | NonGravForces, orbitintegration |
| `SpaceWeather/` | SW-All.csv, `Dst/`, `F30/` | NonGravForces | orbitintegration |
| `IGRF/` | IGRF-14 coefficients | NonGravForces | |
| `CERES/EBAF/` | CERES EBAF fluxes | NonGravForces | |
| `EarthRadiationPressure/` | GROOPS Earth-radiation grids | NonGravForces | |
| `GRACEFO/L1B/RL04/<yyyy>/<yyyy-mm-dd>/` | GRACE-FO Level-1B, one folder per day | gracefoReading (`fetchL1b`, new) | timeSeriesPreparation, lgdToolbox, NonGravForces, orbitintegration |
| `GRACEFO/L1A/RL04/<yyyy>/<yyyy-mm-dd>/` | GRACE-FO Level-1A | gracefoReading | timeSeriesPreparation |
| `GRACEFO/LRI1B/AEI_v52/<yyyy-mm>/` | AEI LRI1B | gracefoReading | orbitintegration |
| `GRACE/L1B/JPL/RL02/<yyyy>/<yyyy-mm-dd>/` | GRACE Level-1B (gets a day folder) | gracefoReading | timeSeriesPreparation |
| `AOD1B/<RL06\|RL07>/<yyyy>/` and `AOD1B/RL06/tides/` | 6-hourly AOD1B and its tide set | orbitintegration | |
| `ITSG/operational/<sat>/<product>/<yyyy>/` | TU Graz kinematic and reduced-dynamic orbits, attitude, non-conservative forces | NonGravForces | timeSeriesPreparation, gracefoReading, orbitintegration |
| `Swarm/DNSxPOD/<yyyy>/`, `TOLEOS/<dataset>/<yyyy>/` | thermospheric densities | NonGravForces | orbitintegration |
| `GravityField/` | everything gravity-field: `TN/`, `DDK/`, `static/` (all ICGEM static models), `series/<name>/` (ICGEM and ITSG series), `series/GAX/`, `loveNumbers/`, `mascon/`, `GravIS/` | shAnalysis (`fetch*`) | lgdToolbox, orbitintegration |
| `Tides/<model>/` | ocean and atmospheric tide models (`graz/<MODEL>`, `desai/`, FES2014b, EOT11a) | orbitintegration | lgdToolbox |
| `ESAESM/` | ESA Earth System Model | by hand (no server) | lgdToolbox, orbitintegration |
| `COSTG/softwareComparison/` | the COST-G benchmark | orbitintegration | |
| `DEM/CopernicusGLO90/` | Copernicus GLO-90 tiles | lgdToolbox | |
| `ETOPO/2022/`, `NaturalEarth/`, `GSHHG/2.3.7/` | relief and coastlines | geoMap (new fetch) | |
| `Fixtures/<toolbox>/` | test files that are not a public product (excerpts, a private repository's fixture tag) | that toolbox | |
| `cache/<toolbox>/` | derived files, safe to delete | that toolbox | |

Changes this makes to today's folders:
- `Ephemeris/spice/` becomes `SPICE/`.
- `GravityStatic/icgem/` and `GravityTimeVariable/icgem/` become `GravityField/static/` and `GravityField/series/`.
- `AOD/` becomes `AOD1B/`.
- `<sat>/<product>/<yyyy>/` at the pool root becomes `ITSG/operational/<sat>/<product>/<yyyy>/`.
- `RawData/tests/realdata/` is dissolved: each file moves into its product folder (Level-1B days, ITSG files).
- geoMap's `<pool>/geoMap/` becomes `ETOPO/`, `NaturalEarth/` and `GSHHG/`.
- shAnalysis' `tests/test_data/` in the repository becomes `Fixtures/shAnalysis/`.

Each toolbox reads the old folder for one release as a fallback, and a setup offers to
move the files (`MovePool=true`, never by default).

## 4. One owner per product

Each product has exactly one owner, the toolbox whose function fetches it. A toolbox
that needs another toolbox's product calls the owner's fetch function, and only when it
already depends on the owner. It never has a second download of its own. NonGravForces'
own finals2000A download (from datacenter.iers.org) goes, for example, and it calls
`referenceSystem.downloadEop`.

## 5. What a setup does by default

With no arguments, every setup:

1. puts the toolbox on the path and saves it (`Save=true`);
2. builds everything it compiles (MEX gateways) and registers its documentation;
3. fetches every model source it compiles;
4. downloads its **test data** into the product folders, from its
   `tests/data/SOURCES.json` (URL, files, size, SHA-256, licence), skipping files
   already there with the recorded digest;
5. downloads its **bulk data**: every product it owns, at the extent its catalogue
   declares as its default (for an open-ended series, the reference days or months the
   catalogue names, not the whole mission);
6. prints what it did and what it skipped.

Every step has an option to turn it off (`Fetch="none"`, `TestData=false`,
`Build="never"`, ...). A step that downloads asks nothing, but it states the size
before it starts and refuses when the pool is not set.

## 6. This toolbox's products

**Owned: none.** timeSeriesPreparation fetches no product as its owner. It reads
gracefoReading's GRACE-FO Level-1A/1B and GRACE Level-1B days and NonGravForces'
ITSG operational products.

**Pool root.** `timeSeriesPreparation.internal.dataPool` is the one resolver
(section 1): the `DataPool` argument, `DATAPOOL`, the preference
`astrobayer/dataPool`, then `READING_DATA_POOL` for one release (1.8.x) with the
warning `timeSeriesPreparation:dataPool:deprecatedVariable`; otherwise the error
`timeSeriesPreparation:dataPool:notSet`. `setupTimeSeriesPreparation(DataPool = ...)`
writes the preference; `tests/dataPoolRoot.m` asks the resolver and makes a
real-data test incomplete (never a pass) when no pool is set.

**Test data.** `setupTimeSeriesPreparation` downloads them by default
(`TestData = true`) from `tests/data/SOURCES.json`, prints the size first, checks
each download's SHA-256 (of the archive, or of the `.gz`), unpacks a day archive
whole into its day folder without keeping the archive, stores a `.gz` as
downloaded, never overwrites a file, and skips a source whose files are all
there. Without a pool it warns (`...:noDataPool`) and skips. The owners do not
offer these fetches yet (gracefoReading's `fetchL1b` is not on its main branch;
NonGravForces has no single-day ITSG fetch), so this setup fetches them itself,
into the owners' folders; it switches to the owners' functions when they exist
(section 4).

| Source ids | Folder below the pool | Files read | Owner | Download | Licence |
|---|---|---|---|---|---|
| `l1b-2020-01-02` ... `l1b-2020-07-12` (12 days) | `GRACEFO/L1B/RL04/2020/<yyyy-mm-dd>/` | ACT1B, TIM1B, CLK1B, THR1B, KBR1B | gracefoReading | `isdc-data.gfz.de`, `gracefo_1B_<date>_RL04.ascii.noLRI.tgz`, 73-148 MB each | unreviewed (provider's terms) |
| `l1a-2020-01-02` | `GRACEFO/L1A/RL04/2020/2020-01-02/` | ACT1A C, D | gracefoReading | `isdc-data.gfz.de`, `gracefo_1A_2020-01-02_RL04.ascii.noLRI.tgz`, 423 MB | unreviewed |
| `grace-l1b-2008-07-02` | `GRACE/L1B/JPL/RL02/2008/2008-07-02/` | ACC1B, THR1B A, B | gracefoReading | `isdc-data.gfz.de`, `grace_1B_2008-07-02_02.tar.gz`, 32 MB | unreviewed |
| `itsg-ncf-2020-01-02` | `ITSG/operational/GRACEFO-1/nonConservativeForces/2020/` | the `.txt.gz` as downloaded | NonGravForces | `ftp.tugraz.at`, 0.3 MB | unstated |

About 2.1 GB (2 069 MB, the sum of the list's MB) of downloads in all; the unpacked days take more, since every product
of the day is kept. `tests/TestDataSources.m` ties the list to the tests: every
file must sit in one of these folders, be read by a pool test, and every literal
pool day of a test must be listed.

**Old folders (read until 1.8.x only).** The tests also read the folders of 1.7.0
when the new one lacks the file: GRACE RL02 directly in `GRACE/L1B/JPL/RL02/<yyyy>/`,
and the ITSG products at `<pool>/GRACEFO-1/`. Nothing is moved: this toolbox
owns neither product, so moving them (`MovePool = true`) belongs to the owners'
setups.
