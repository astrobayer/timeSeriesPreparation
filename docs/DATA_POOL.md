# The data pool: how and where every toolbox stores its data

Approved 2026-11-28; sections 3 to 5 revised 2026-11-30 after the rollout of
`PLAN_USER_DATA_LEAN_CI.md` (no toolbox setup downloads; the user provides the data);
sections 2 to 5 revised 2026-12-01 (every file stays as it was downloaded: no
unpacking, no renaming, no sorting). This text is `docs/DATA_POOL.md` in every toolbox
repository, the same in each, followed by that toolbox's own product table (section 6).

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

## 2. One folder per product, files as downloaded

A product folder is named after the **product**, never after a toolbox. Below it, the
folders are those of the upstream server, so that a download (by hand, `wget -r`, or a
toolbox's `downloadData`) lands where the readers look:

    <pool>/<Mission or source>/<Product>/<Release>/<yyyy>/

**Every file stays exactly as it was downloaded.** Nothing is unpacked, renamed or
sorted into sub-folders:

- upstream file names are kept unchanged;
- compressed files (`.gz`) stay compressed;
- archives (`.tgz`, `.tar.gz`, `.zip`) are kept as they are, in the folder they were
  downloaded to.

The readers open `.gz` files and archives themselves. What they extract from an archive
goes to `<pool>/cache/<toolbox>/<path of the archive below the pool>/`, is reused while
the archive is unchanged, and is safe to delete; where the pool is not writable it goes
below `tempdir` instead. Nothing a reader extracts is ever written into a product folder.

## 3. The product folders

| Folder below the pool | Content, as downloaded | Owner (documents it) | Also read by |
|---|---|---|---|
| `EOP/` | IERS `eopc04.1962-now` (EOP 20 C04), `finals2000A.all` | referenceSystem (`downloadData`) | NonGravForces, orbitintegration |
| `SPICE/` | NAIF kernels: de440s, de440, pck, moon, sb441, **gm_de440.tpc, de421.bsp** | referenceSystem (`downloadData`) | NonGravForces, orbitintegration |
| `SpaceWeather/` | SW-All.csv, `Dst/`, `F30/` | NonGravForces | orbitintegration |
| `IGRF/` | IGRF-14 coefficients | NonGravForces | |
| `CERES/EBAF/` | CERES EBAF fluxes | NonGravForces | |
| `EarthRadiationPressure/` | GROOPS Earth-radiation grids | NonGravForces | |
| `ModelSources/<model>/` | model source code (NRLMSISE-00, `nrlmsis2.1.tar.gz`, HWM14, DTM2020) | NonGravForces | |
| `GRACEFO/L1B/RL04/<yyyy>/` | GRACE-FO Level-1B, `gracefo_1B_<yyyy-mm-dd>_RL04.ascii.<noLRI\|LRI\|ACX\|ACX2>.tgz` | gracefoReading | timeSeriesPreparation, lgdToolbox, NonGravForces, orbitintegration, lsqvce |
| `GRACEFO/L1A/RL04/<yyyy>/` | GRACE-FO Level-1A, `gracefo_1A_<yyyy-mm-dd>_RL04.ascii.<noLRI\|LRI\|ACX2>.tgz` | gracefoReading | timeSeriesPreparation, lgdToolbox |
| `GRACEFO/LRI1B/AEI_v54/<yyyy>/` | AEI LRI1B v54, `<yyyy>-month<mm>_RL54_Level1B.tgz` | gracefoReading | orbitintegration |
| `GRACE/L1B/JPL/RL02/<yyyy>/` | GRACE Level-1B, `grace_1B_<yyyy-mm-dd>_02.tar.gz` | gracefoReading | timeSeriesPreparation |
| `AOD1B/<RL06\|RL07>/<yyyy>/` and `AOD1B/RL06/tides/` | 6-hourly AOD1B (`.asc.gz`) and its tide set | orbitintegration | |
| `ITSG/operational/<sat>/<product>/<yyyy>/` | TU Graz kinematic and reduced-dynamic orbits, attitude, non-conservative forces (`.txt.gz`) | NonGravForces | timeSeriesPreparation, gracefoReading, orbitintegration |
| `Swarm/DNSxPOD/<yyyy>/`, `TOLEOS/<dataset>/<yyyy>/` | thermospheric densities | NonGravForces | orbitintegration |
| `GravityField/` | everything gravity-field: `TN/`, `DDK/`, `static/` (all ICGEM static models), `series/<name>/` (ICGEM and ITSG series, `.gfc` files or the series archive as downloaded), `series/GAX/`, `loveNumbers/`, `mascon/`, `GravIS/` | shAnalysis | lgdToolbox, orbitintegration |
| `Tides/<model>/` | ocean and atmospheric tide models (`graz/<MODEL>.zip`, `desai/`, FES2014b, EOT11a) | orbitintegration | lgdToolbox |
| `ESAESM/` | ESA Earth System Model | by hand (no server) | lgdToolbox, orbitintegration |
| `COSTG/softwareComparison/` | the COST-G benchmark | orbitintegration | |
| `DEM/CopernicusGLO90/` | Copernicus GLO-90 tiles | lgdToolbox | |
| `ETOPO/2022/`, `NaturalEarth/` (`ne_10m_coastline.zip`), `GSHHG/2.3.7/` (`gshhg-bin-2.3.7.zip`) | relief and coastlines | geoMap | |
| `Fixtures/<toolbox>/` | test files that are not a public product (excerpts, a private repository's fixture tag) | that toolbox | |
| `cache/<toolbox>/` | derived and extracted files, safe to delete | that toolbox | |

Changes the revision of 2026-12-01 makes to today's folders (no fallback: an unpacked
copy is not read; download the product again or put the archive back):
- `GRACEFO/L1B/RL04/<yyyy>/<yyyy-mm-dd>/` (unpacked day folders) becomes the `.tgz`
  archives in `GRACEFO/L1B/RL04/<yyyy>/`; the same for `GRACEFO/L1A/RL04/` and
  `GRACE/L1B/JPL/RL02/` (`.tar.gz`). The checksum file is no longer renamed.
- AEI LRI1B release v52 (`GRACEFO/LRI1B/AEI_v52/`) is no longer read; release v54
  replaces it: `GRACEFO/LRI1B/AEI_v54/<yyyy>/`, one `<yyyy>-month<mm>_RL54_Level1B.tgz`
  per month, as AEI serves it.
- `Tides/graz/<MODEL>/` becomes `Tides/graz/<MODEL>.zip`.
- `NaturalEarth/ne_10m_coastline.*` and `GSHHG/2.3.7/gshhs_*.b` become the downloaded
  `.zip` archives in the same folders.
- `EOP/eopc04_20.1962-now` becomes `EOP/eopc04.1962-now`, the name the IERS serves.
- Every other file that had to be renamed or moved after the download keeps its
  upstream name and place (section 6 of the owner lists them).

Each toolbox still reads the folders the revision of 2026-11-30 replaced (`Ephemeris/spice/`,
`AOD/`, ...) for one release as a fallback, and a setup offers to move the files
(`MovePool=true`, never by default).

## 4. One documenting toolbox per product

Each product is documented by exactly one toolbox, its owner: section 6 of that toolbox
names the source, the files and the folder. A toolbox that reads another's product
points to the owner's section 6. No setup downloads anything. Four toolboxes have a
download function, which you call yourself, and each writes the files exactly as a
download by hand would (section 2): `referenceSystem.downloadData` (EOP, SPICE),
`shLowLevel.downloadData` (shAnalysis: the ITSG and ICGEM series, TN, DDK, GAX, GravIS,
the Love numbers and CSR's mascons into `GravityField/`), `NonGravForces.downloadData`
(NonGravForces' products) and `gracefoReading.downloadL1b` / `gracefoReading.downloadL1a`
(the GRACE-FO Level-1B and Level-1A archives from ISDC into `GRACEFO/L1B/RL04/` and
`GRACEFO/L1A/RL04/`).

## 5. What a setup does

With no arguments, every setup:

1. puts the toolbox on the path and saves it (`Save=true`; CI passes `Save=false`);
2. builds everything it compiles (MEX gateways) and registers its documentation;
3. checks the pool. For every product the toolbox reads, it prints whether it is there,
   and for each missing one where to download it, which files, and the folder below the
   pool where they go, as they are. Without a pool it prints how to set `DATAPOOL`.
   Missing data never make the setup fail.

The tests that run on every change use only small excerpts committed to the
repository. The tests that read the full data in the pool (tag `realdata`) and the
speed tests (tag `speed`) run only when you start them, and a realdata test skips
when its data are absent.

## 6. This toolbox's products

**Owned: none.** timeSeriesPreparation documents no product and downloads nothing
(2.0.0). It reads gracefoReading's GRACE-FO Level-1A/1B and GRACE Level-1B days and
NonGravForces' ITSG operational products, and only its `realdata` tests read them:
no function of the toolbox needs the pool. Where to download each product is in its
owner's `docs/DATA_POOL.md` section 6. Every file stays as it was downloaded
(section 2): the Level-1A/1B days are the daily archives in their year folder, never
unpacked (2.1.0).

| Product | Folder below the pool | Files, as downloaded | Owner (documents it) | Read by |
|---|---|---|---|---|
| GRACE-FO Level-1B RL04, daily archives | `GRACEFO/L1B/RL04/<yyyy>/` | `gracefo_1B_<yyyy-mm-dd>_RL04.ascii.<noLRI\|LRI\|ACX>.tgz` | gracefoReading | TestDefectCatalogueRealData, TestIntegrationRealData, TestTemplatesRealData, TestCrnVerification |
| GRACE-FO Level-1A RL04, daily archives | `GRACEFO/L1A/RL04/<yyyy>/` | `gracefo_1A_<yyyy-mm-dd>_RL04.ascii.<noLRI\|LRI>.tgz` | gracefoReading | TestCrnVerification |
| GRACE Level-1B RL02 (JPL), daily archives | `GRACE/L1B/JPL/RL02/<yyyy>/` | `grace_1B_<yyyy-mm-dd>_02.tar.gz` | gracefoReading | TestIntegrationRealData |
| ITSG non-conservative forces, GRACEFO-1 | `ITSG/operational/GRACEFO-1/nonConservativeForces/<yyyy>/` | `GRACEFO-1_nonConservativeForces_<yyyy-mm-dd>.txt.gz` | NonGravForces | TestIntegrationRealData |

This table is `timeSeriesPreparation.internal.dataCatalogue`, which
`setupTimeSeriesPreparation` prints with `[ok]`/`[missing]`; `tests/TestPoolReport.m`
keeps the two in step. A product is `[ok]` when its folder holds a file named as in
the third column; an unpacked day folder does not count.

**How the realdata tests read the archives.** `tests/poolDayFile.m` asks
`gracefoReading.poolFiles` (gracefoReading 2.2.0 or later) for the members of a day
that match a file name, e.g. `ACT1B_2020-01-02_C_*.txt`. gracefoReading opens the
day's archives (a day's instrument files may be spread over its noLRI, LRI and ACX
archives), extracts them into `<pool>/cache/gracefoReading/<path of the archive>/`
(below `tempdir` when the pool is not writable), reuses that while the archive is
unchanged, and never writes into a product folder. A test is incomplete when its
day's archive is absent and fails when an archive cannot be opened. The cache is
safe to delete.

**The days the realdata tests read** (`timeSeriesPreparationCiGate(Suite = "realdata")`):

| Day | Archives (in the folders above) | Members read | Tests |
|---|---|---|---|
| GRACE-FO 2020-01-02 L1B | `gracefo_1B_2020-01-02_RL04.ascii.*.tgz` | ACT1B, TIM1B, CLK1B of C and D | TestCrnVerification, TestIntegrationRealData/realDayAgainstItsg (ACT1B C) |
| GRACE-FO 2020-01-02 L1A | `gracefo_1A_2020-01-02_RL04.ascii.*.tgz` | ACT1A of C and D | TestCrnVerification |
| GRACE-FO L1B 2020-01-04, -08, -09, -14, -15, -18, -19, -22, 2020-07-01, -09, -12 | `gracefo_1B_<day>_RL04.ascii.*.tgz` | ACT1B C/D, KBR1B Y, THR1B D, as each test names them | TestDefectCatalogueRealData, TestTemplatesRealData |
| GRACE 2008-07-02 L1B RL02 | `grace_1B_2008-07-02_02.tar.gz` | ACC1B and THR1B of A and B | TestIntegrationRealData/classicDaysEndToEnd |
| ITSG GRACEFO-1 2020-01-02 | `GRACEFO-1_nonConservativeForces_2020-01-02.txt.gz` (read compressed) | | TestIntegrationRealData/realDayAgainstItsg |

**The fast tests** (every pull request) read only the committed excerpts of
`tests/data/excerpts/` (17 files, 3.8 MB), cut from these days by
`tests/data/make_excerpts.m`, which takes each source file out of the day's archive
with `gracefoReading.poolFiles`; their provenance is `tests/data/SOURCES.json` and
`tests/data/excerpts/README.md`, checked by `tests/TestDataSources.m`. Below
`excerpts/` the files keep one folder per day (the pool's layout before 2026-12-01);
that is the committed record, not a pool layout. `tests/TestPoolDayFile.m` builds
archives from two excerpts in a temporary pool and checks the archive path on every
pull request.

**Pool root.** `timeSeriesPreparation.internal.dataPool` is the one resolver
(section 1): the `DataPool` argument, `DATAPOOL`, the preference
`astrobayer/dataPool`; otherwise the error `timeSeriesPreparation:dataPool:notSet`.
`READING_DATA_POOL` is no longer read (2.0.2). `setupTimeSeriesPreparation(DataPool = ...)`
writes the preference; `tests/dataPoolRoot.m` asks the resolver and makes a
realdata test incomplete (never a pass) when no pool is set.

**Old folders.** Since 2.1.0 the unpacked day folders (`GRACEFO/L1B/RL04/<yyyy>/<yyyy-mm-dd>/`,
the same for L1A and GRACE RL02) are not read, and there is no fallback: download
the day again or put its archive back into the year folder. Since 2.0.2 the 1.7.0
folders (GRACE RL02 directly in `GRACE/L1B/JPL/RL02/<yyyy>/` as files, the ITSG
products at `<pool>/GRACEFO-1/`) are not read either.
