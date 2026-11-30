# The data pool: how and where every toolbox stores its data

Approved 2026-11-28; sections 3 to 5 revised 2026-11-30 after the rollout of
`PLAN_USER_DATA_LEAN_CI.md` (no toolbox setup downloads; the user provides the data).
This text is `docs/DATA_POOL.md` in every toolbox repository, the same in each, followed
by that toolbox's own product table (section 6).

## 1. One root

All data of all toolboxes live below one folder, the **pool**. Each product is stored
once, in one folder, whichever toolbox documents it or reads it.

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

| Folder below the pool | Content | Owner (documents it) | Also read by |
|---|---|---|---|
| `EOP/` | IERS EOP 20 C04, finals2000A | referenceSystem (`downloadData`) | NonGravForces, orbitintegration |
| `SPICE/` | NAIF kernels: de440s, de440, pck, moon, sb441, **gm_de440.tpc, de421.bsp** | referenceSystem (`downloadData`) | NonGravForces, orbitintegration |
| `SpaceWeather/` | SW-All.csv, `Dst/`, `F30/` | NonGravForces | orbitintegration |
| `IGRF/` | IGRF-14 coefficients | NonGravForces | |
| `CERES/EBAF/` | CERES EBAF fluxes | NonGravForces | |
| `EarthRadiationPressure/` | GROOPS Earth-radiation grids | NonGravForces | |
| `GRACEFO/L1B/RL04/<yyyy>/<yyyy-mm-dd>/` | GRACE-FO Level-1B, one folder per day | gracefoReading | timeSeriesPreparation, lgdToolbox, NonGravForces, orbitintegration |
| `GRACEFO/L1A/RL04/<yyyy>/<yyyy-mm-dd>/` | GRACE-FO Level-1A | gracefoReading | timeSeriesPreparation |
| `GRACEFO/LRI1B/AEI_v52/<yyyy-mm>/` | AEI LRI1B | gracefoReading | orbitintegration |
| `GRACE/L1B/JPL/RL02/<yyyy>/<yyyy-mm-dd>/` | GRACE Level-1B (gets a day folder) | gracefoReading | timeSeriesPreparation |
| `AOD1B/<RL06\|RL07>/<yyyy>/` and `AOD1B/RL06/tides/` | 6-hourly AOD1B and its tide set | orbitintegration | |
| `ITSG/operational/<sat>/<product>/<yyyy>/` | TU Graz kinematic and reduced-dynamic orbits, attitude, non-conservative forces | NonGravForces | timeSeriesPreparation, gracefoReading, orbitintegration |
| `Swarm/DNSxPOD/<yyyy>/`, `TOLEOS/<dataset>/<yyyy>/` | thermospheric densities | NonGravForces | orbitintegration |
| `GravityField/` | everything gravity-field: `TN/`, `DDK/`, `static/` (all ICGEM static models), `series/<name>/` (ICGEM and ITSG series), `series/GAX/`, `loveNumbers/`, `mascon/`, `GravIS/` | shAnalysis | lgdToolbox, orbitintegration |
| `Tides/<model>/` | ocean and atmospheric tide models (`graz/<MODEL>`, `desai/`, FES2014b, EOT11a) | orbitintegration | lgdToolbox |
| `ESAESM/` | ESA Earth System Model | by hand (no server) | lgdToolbox, orbitintegration |
| `COSTG/softwareComparison/` | the COST-G benchmark | orbitintegration | |
| `DEM/CopernicusGLO90/` | Copernicus GLO-90 tiles | lgdToolbox | |
| `ETOPO/2022/`, `NaturalEarth/`, `GSHHG/2.3.7/` | relief and coastlines | geoMap | |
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

## 4. One documenting toolbox per product

Each product is documented by exactly one toolbox, its owner: section 6 of that toolbox
names the source, the files and the folder. A toolbox that reads another's product
points to the owner's section 6. No setup downloads anything. The one download function
is `referenceSystem.downloadData`, which you call yourself: with no arguments it
downloads all of referenceSystem's products (EOP, SPICE), or only the products you name.

## 5. What a setup does

With no arguments, every setup:

1. puts the toolbox on the path and saves it (`Save=true`; CI passes `Save=false`);
2. builds everything it compiles (MEX gateways) and registers its documentation;
3. checks the pool. For every product the toolbox reads, it prints whether it is there,
   and for each missing one where to download it, which files, and the folder below the
   pool where they go (and whether to unpack them). Without a pool it prints how to set
   `DATAPOOL`. Missing data never make the setup fail.

The tests that run on every change use only small excerpts committed to the
repository. The tests that read the full data in the pool (tag `realdata`) and the
speed tests (tag `speed`) run only when you start them, and a realdata test skips
when its data are absent.

## 6. This toolbox's products

**Owned: none.** timeSeriesPreparation documents no product and downloads nothing
(2.0.0). It reads gracefoReading's GRACE-FO Level-1A/1B and GRACE Level-1B days and
NonGravForces' ITSG operational products, and only its `realdata` tests read them:
no function of the toolbox needs the pool. Where to download each product and which
files to take is in its owner's `docs/DATA_POOL.md` section 6.

| Product | Folder below the pool | Owner (documents it) | Read by |
|---|---|---|---|
| GRACE-FO Level-1B RL04, one day per folder | `GRACEFO/L1B/RL04/<yyyy>/<yyyy-mm-dd>/` | gracefoReading | TestDefectCatalogueRealData, TestIntegrationRealData, TestTemplatesRealData, TestCrnVerification |
| GRACE-FO Level-1A RL04, one day per folder | `GRACEFO/L1A/RL04/<yyyy>/<yyyy-mm-dd>/` | gracefoReading | TestCrnVerification |
| GRACE Level-1B RL02 (JPL), one day per folder | `GRACE/L1B/JPL/RL02/<yyyy>/<yyyy-mm-dd>/` | gracefoReading | TestIntegrationRealData |
| ITSG non-conservative forces, GRACEFO-1 | `ITSG/operational/GRACEFO-1/nonConservativeForces/<yyyy>/` | NonGravForces | TestIntegrationRealData |

This table is `timeSeriesPreparation.internal.dataCatalogue`, which
`setupTimeSeriesPreparation` prints with `[ok]`/`[missing]`; `tests/TestPoolReport.m`
keeps the two in step.

**The days the realdata tests read** (`timeSeriesPreparationCiGate(Suite = "realdata")`;
each test is incomplete when its day is absent):

| Day | Files | Tests |
|---|---|---|
| GRACE-FO 2020-01-02 L1B | ACT1B, TIM1B, CLK1B of C and D | TestCrnVerification, TestIntegrationRealData/realDayAgainstItsg (ACT1B C) |
| GRACE-FO 2020-01-02 L1A | ACT1A of C and D | TestCrnVerification |
| GRACE-FO L1B 2020-01-04, -08, -09, -14, -15, -18, -19, -22, 2020-07-01, -09, -12 | ACT1B C/D, KBR1B Y, THR1B D, as each test names them | TestDefectCatalogueRealData, TestTemplatesRealData |
| GRACE 2008-07-02 L1B RL02 | ACC1B and THR1B of A and B | TestIntegrationRealData/classicDaysEndToEnd |
| ITSG GRACEFO-1 2020-01-02 | `GRACEFO-1_nonConservativeForces_2020-01-02.txt.gz` (kept compressed) | TestIntegrationRealData/realDayAgainstItsg |

**The fast tests** (every pull request) read only the committed excerpts of
`tests/data/excerpts/` (17 files, 3.8 MB), cut from these days by
`tests/data/make_excerpts.m`; their provenance is `tests/data/SOURCES.json`
and `tests/data/excerpts/README.md`, checked by `tests/TestDataSources.m`.

**Pool root.** `timeSeriesPreparation.internal.dataPool` is the one resolver
(section 1): the `DataPool` argument, `DATAPOOL`, the preference
`astrobayer/dataPool`; otherwise the error `timeSeriesPreparation:dataPool:notSet`.
`READING_DATA_POOL` is no longer read (2.0.2). `setupTimeSeriesPreparation(DataPool = ...)`
writes the preference; `tests/dataPoolRoot.m` asks the resolver and makes a
realdata test incomplete (never a pass) when no pool is set.

**Old folders.** Since 2.0.2 the realdata tests read only the folders of section 3;
the 1.7.0 folders (GRACE RL02 directly in `GRACE/L1B/JPL/RL02/<yyyy>/`, the ITSG
products at `<pool>/GRACEFO-1/`) are no longer read. Moving files there belongs to
the owners of the products.
