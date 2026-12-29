# Changelog — timeSeriesPreparation

Semantic versioning (`ci-actions/VERSIONING.md`); `+timeSeriesPreparation/Contents.m`
is the single version source. Work packages are the rows of `docs/CONCEPT.md` 10.1.

## 4.3.1 — 2026-12-29

- `crnApply` sums its window for 4096 outputs at a time and reads outputs a constant step apart as
  a range: 11 times faster for a day of 10 Hz input at 1 Hz output, 1.8 times at 10 Hz output. The
  operations and their order are the same, so every result is bitwise the one before.

## 4.3.0 — 2026-12-28

- `noiseReference` gains twelve published models beside the four it had: ranging `LRI-inorbit`,
  `NGGM`, `NGGM-goal`; accelerometers `NGGM-ACC` (the pair, `info.perPair`), `ACC-2007`,
  `ACC-2014`, `H-STAR`, `S-GRS`, `S-GRS-drag`, `ACC-low`; the angles of `SCA1B`; the time tags,
  `clock`. New option `Separation_m` for the two laser models that scale with it, new output
  field `info.perPair`. The four existing models return what they did.

## 4.2.0 — 2026-12-24

- Residual diagnosis: is it noise or an unmodelled signal? `repeatability` (split-half share of the
  variance that returns at the same place, with a null distribution), `predictedShare` (a linear
  model's share for data it has not seen), `crossCorrelation` (raw, over common epochs, for a list
  of lags) and `splitBands` (a series cut into bands that add up to it). The method, the formulas
  and an example with GRACE-FO data: `docs/RESIDUAL_DIAGNOSIS.md`. Nothing else changes.

## 4.1.0 — 2026-12-21

- Messaging through the common logbook (ci-admin `docs/OPTIONS_STANDARD.md` R8): every message
  goes through `timeSeriesPreparation.internal.logbook`, carried word for word with
  `tests/tLogbook.m` and `tests/tOptionsConformance.m` 1.3.0. `tsmodels.tsModelDisp`,
  `setup_timeSeriesPreparation` and `runTest_timeSeriesPreparation` take `FileID` (default -1,
  none) and `ShowOnScreen` (default true). Nothing changes for a caller who gives neither.

## 4.0.2 — 2026-12-19

- The fast tests read gracefoReading's committed excerpts from `tests/data/realdata`, where
  gracefoReading 4.1.1 moved them (was `tests/realdata`), through the one helper
  `tests/gracefoReadingFixture.m` (TestArcContract, TestConfig, TestMask, TestQcPort,
  tNgfQcScreen). The files are byte-identical in both places.
- **CI:** gracefoReading sibling v2.2.0 -> v6.0.1. The old pin still had `tests/realdata` and
  so hid the move; against a current gracefoReading these 11 tests failed. lsqvce sibling
  v7.0.1 -> v10.0.1, the latest release (the owner, 2026-12-19: "Move the pin").

## 4.0.1 — 2026-12-19

- The common entry helper `optionsEntry` 1.3.0 (ci-admin #69): a call that gives only small
  name-value pairs, or only a stamped options struct, is answered from a memo of what the
  engine returned for the same input. No result changes.

## 4.0.0 — 2026-12-18

MAJOR: every name-value option goes through the common options engine of the astrobayer
toolboxes (ci-admin `docs/OPTIONS_STANDARD.md`).

Added:

- `timeSeriesPreparation.optionSet(target, ...)`: the options of any function as one
  complete, checked, stamped struct; `"-doc"` prints them. Every function with options
  takes name-value pairs, that struct, or both (pairs win).
- The carried files `private/optionsEngine.m`, `+internal/optionsEntry.m`,
  `tests/tOptionsEngine.m`, `tests/tOptionsConformance.m`.

Changed:

- 47 functions and methods take their options through the engine. Option names are
  exact; a wrong option raises `timeSeriesPreparation:options:<kind>` (`unknownName`
  with the nearest name, `badType`, `badSize`, `badRange`, `notAllowed`, `badValue`)
  instead of MATLAB's validator identifiers.

## 3.0.2 — 2026-12-14

PATCH: the repository becomes public, and two archives leave it. No function,
option or identifier changes; no numerical result changes.

Removed (the owner, 2026-12-14: "remove both and two suites. The equivalence has
been proven."):

- `docs/dev/inputs/AccelBiasScaleToolbox_v2.4.2.zip` and
  `docs/dev/inputs/sigtools_v1.3.1.zip`, from the tree and from the history (the
  repository is a fresh one; the old one is archived privately). Their digests
  stay in `docs/dev/inputs/README.md`.
- `TestSigtoolsEquivalence` (ORC-8, 42 tests: every converted sigtools function
  against v1.3.1, bit for bit or as a listed departure) and `TestSigtoolsImport`
  (1 test: the archive is covered completely). Both unzipped the sigtools
  archive. **What is lost with them:** no test compares the functions with
  sigtools v1.3.1 any more, and the list of deliberate departures that
  `TestSigtoolsEquivalence` carried in its help is no longer in the repository
  (HANDOVER, release 2.2.0, keeps the table of the numerics review). The
  functions' own suites and `TestNumericsReview` are unchanged.

Changed:

- Help texts that said `TestSigtoolsEquivalence` holds or compares something say
  that it did so to 3.0.1; references into the sigtools archive say that it was in
  `docs/dev/inputs` to 3.0.1. 26 mentions and 19 locations; generated pages follow.
- `TestSigtoolsLegacy/legacyCaseCountIsTwentyNine` names a new fast representative
  (CI_GUIDE D-27, rule 5): `TestSigtoolsLegacyList/runnerNamesTheCasesOfTheList`
  (new), which holds without running the legacy runner that its case table, its
  local functions and `TestSigtoolsLegacy`'s `Case` list are the same 29 names.
- `LICENSE`: the copyright holder is Matthias Weigelt (was `astrobayer`).

## 3.0.1 — 2026-12-12

PATCH: the file layout every astrobayer toolbox shares (ci-admin
`docs/REPO_LAYOUT.md`). No function, option or identifier changes.

- `demos/` is `examples/`; the setup puts `examples/` on the path.
- The Python oracles of `tests/tools/pyxcheck` are in `tests/oracles/pyxcheck`;
  `checkTierRepresentatives.py` is in `tools/`.
- `docs/inputs` and `docs/references` are in `docs/dev/`.
- New `CLAUDE.md`; the README opens with Install, Tests, Data, Layout,
  Documentation and Licence.

## 3.0.0 — 2026-12-11

MAJOR: one setup and one test entry point, named after the repository; nothing
looks a data folder up; paths are absolute (ci-admin CI_GUIDE D-28 and
`docs/SETUP_TEST_DATA.md`, the owner's rules for every astrobayer toolbox,
2026-12-11). No numerical result changes. Migration table: `docs/DATA_POOL.md` 6.1.

Breaking:

- **`setupTimeSeriesPreparation` is `setup_timeSeriesPreparation`**, no alias. It
  saves the path (`Save = false` for CI and tests), reports the optional
  gracefoReading with the repository and setup to use, and prints for every product
  the realdata tests read the owner, the files as downloaded and the folder they go
  to. `DataPool` is inspected only (absolute, existing; never created, never saved);
  without it nothing is looked up, `DATAPOOL` included. `GracefoReading` is removed
  (`setup:removedOption`): a setup sets up no dependency. The preference
  `astrobayer/dataPool` is no longer written.
- **`timeSeriesPreparationCiGate` is `runTest_timeSeriesPreparation(tier)`**, tiers
  `"fast"` (the pull-request tier, `Suite = "unit"` before) and `"deep"` (every test;
  `"realdata"`, `"speed"` and `"all"` before). `DataPool` hands the deep tier its
  folder as `DATAPOOL`; the fast tier unsets it. The path and `DATAPOOL` are put back
  after the run. Coverage and the search database are off by default (CI turns them
  on); `Exit = true` ends a batch MATLAB with 0 or 1.
- **Identifiers** `timeSeriesPreparation:setupTimeSeriesPreparation:*` are
  `timeSeriesPreparation:setup:*`, `:timeSeriesPreparationCiGate:*` are
  `timeSeriesPreparation:runTest:*`; `setupTimeSeriesPreparation:noGracefoReading` is
  gone with its option.
- **`internal.dataPool`** reads the argument, else `DATAPOOL`; the preference and the
  option `Preference` are gone; a relative root is `path:notAbsolute`, a missing one
  `dataPool:noSuchFolder`.
- **Paths are absolute** (`timeSeriesPreparation:path:notAbsolute`): `exportNetcdf`'s
  file, `report`'s `ExportTo`, `cfg.run.outDir` and `cfg.run.cacheDir`. `readNetcdf`
  takes an absolute path or a bare file name that `which` finds on the MATLAB path
  (the owner's amendment of the same day); `./x.nc` is refused.

Added: `internal.requireAbsolutePath` and `internal.resolveFilePath`, the one place
each rule is decided. `docs/DATA_POOL.md` sections 1-5 are the common text of every
astrobayer toolbox again, section 6 says how they read here.

Tests: `TestCiGate` is `TestRunTest` (+3: path restored, DataPool with fast refused,
relative paths refused; the DATAPOOL test covers fast, deep and deep with DataPool);
`TestSetup` +3 (DataPool inspected not stored, an omitted pool looks nothing up, a
bad DataPool refused before saving); `TestDataPool` rewritten (+2: relative and
missing root); `TestHelpExamples` +2 (the two helpers). Fast tier 863 -> 873.

## 2.3.3 — 2026-12-10

PATCH, tests and CI only: the tiers follow what a test protects, not its
time (ci-admin CI_GUIDE D-27; owner, 2026-12-10). No package function changes.

- **The +qc equivalence gate runs on every pull request again.**
  `TestQcEquivalence` was `extended` as a whole for its speed tests, so its
  correctness tests ran only in the speed tier; five cases (detectImpulsesPriors,
  detectImpulsesThreeAxes, detectJumpsSlope, screenFull, screenManyImpulses)
  have been red since 2.2.0 without anyone seeing it. Measured against the
  frozen port, every event is unchanged and only `sigma`, `confidence`,
  `score` and `sigmaCorr` differ, the fields the 2.2.0 fixes N-009
  (detectJumps slope-jump variance) and N-018 (detectImpulses MAD over the
  evaluable samples) changed on purpose. Those cases now declare the
  departure: the named fields are left out, the rest stays bit for bit, and a
  departure that disappears fails. The class tag is gone; its three speed
  tests keep the tag `speed`.
- **Back in the fast tier** (unchanged, 0.05-9 s each on matthiaspc):
  `tsmodelsTest/fitAlwaysStationary`, `wrappersMatchCore`,
  `tsmodelsExtraTest/bootstrapForecastNonSeasonal`, `highOrderStaysInRegion`,
  `TestReport/exportWritesFiles` and `campaignIndex` (the only tests of the
  PNG and HTML export), `TestSigtoolsDemos/launcherFindsEveryDemo`.
- **New:** `tsmodelsTest/missARMARecovery`, the class-based twin of the
  legacy case `test_miss_arma_recovery` (same model, length, gaps and
  tolerances), the one legacy case without one (10.9 s on matthiaspc).
- **Representatives.** Every deep correctness test (tag `realdata` or
  `extended`, not `speed`) names in a `% Representative:` comment the fast
  tests that keep its code path, or is one of three owner exceptions:
  `TestCampaign/parallelEqualsSerial` (a parallel pool),
  `TestIntegrationRealData/realDayAgainstItsg` (ITSG data cannot be
  committed), `TestSigtoolsDemos/demoRuns` (the demos run only there).
  `TestCrnVerification` stays deep (owner); the statistical multi-seed studies
  stay deep and name the single-seed fits of the same estimators.
  `tests/tools/checkTierRepresentatives.py` checks it in the static step, with
  a self-test (6 injected defects).
- Tiers: unit 834 -> 863, speed 81 -> 53, realdata 14.
- Version 2.3.3 in `Contents.m`, the help footers and the generated pages.

## 2.3.2 — 2026-12-09

PATCH, CI only (owner, 2026-12-09: as few GitHub-hosted minutes as possible,
one A8 job per push).

- **`ci.yml`** calls `astrobayer/ci-actions` `matlab-local.yml@v2.1.0`. The
  hosted job `audit` (the shared actions matlab-audit and matlab-docs) runs
  first in the local job on A8 (input `script`), from a sibling checkout of
  ci-actions at the same tag; a pull request costs no GitHub-hosted minute.
  The required check is `local / MATLAB local` alone (ci-admin `repos.json`).
- Version 2.3.2 in `Contents.m`, the help footers and the generated pages.

## 2.3.1 — 2026-12-05

PATCH: the gate's findings of the readability review of 2.2.1.

- **`timeSeriesPreparationCiGate`** finds every test class that MATLAB
  excluded from the suite. Before, it read `lastwarn` after
  `TestSuite.fromFolder`, so an exclusion followed by any other warning
  passed. It now compares the test class files with the suite, and the
  `:excluded` message names each missing file. Help: DESCRIPTION in steps,
  LIMITATIONS names DATAPOOL only; internal names `isRealdata`, `isSlow`.
- **Tests:** `TestCiGate/everyExcludedClassIsNamed`,
  `TestCiGate/helperFilesAreNotExcluded`. Fast tier 832 -> 834.

## 2.3.0 — 2026-12-05

The fixes of the readability review of 2.2.1 (owner, 2026-12-05: "Fix all of
them and test the suspects"). MINOR: new options, functions and fields; every
renamed option keeps its old name as a deprecated alias until 3.0.0, and every
renamed output field is returned under both names. No error identifier is
renamed. Readability fixes leave the numbers bit-identical; numbers change only
where a suspected defect was confirmed. The record, finding by finding, is in
HANDOVER ("Readability review fixes, release 2.3.0").

- **New functions.** `gpsnsToUtc` and `utcToGpsns` (exact to the nanosecond;
  they replace four private copies of the conversion);
  `spectral.synthFromPsd` and `spectral.synthFromArma` (the two forms of
  `synthTimeSeries`); internal helpers moved out of repeated code
  (`internal.fnv1a32`, `armaStateSpace`, `kalmanFilter`, `nConditioned`,
  `normInv`, `pacf2coef`, `assignPriors`, `suppressPeaks`, `validateEpoch`,
  `validatePriors`, `isLogSpacedGrid`, `mustBeTextOption`,
  `resolveRenamedOption`).
- **Renamed options (old name accepted until 3.0.0; both names given and
  different -> `<function>:aliasConflict`).** `fill` MaxGap -> MaxGapDuration;
  `noise` MaxLag -> AcvMaxLag, Lags -> LjungBoxLags; `observability` Names ->
  RegressorNames; `regressDrivers` Names -> ParameterNames; `crossval` Gap ->
  Buffer; `correlate` AcfLags -> AcfMaxLag; `qc.screen` Priors -> JumpPriors,
  Thrusters -> ImpulsePriors; `tsFitArima`/`tsFitSarima` Condition ->
  NCondition; `powerSpectrum` NBootstrap -> NBoot, NAvg -> WelchAverages,
  UniformTol -> UniformGridTolerance, WindowParam -> WindowParameter;
  `spec2acv` Window -> Taper, WindowParam -> TaperParameter, GridTol ->
  UniformGridTolerance; `plotAllanVariance` CiLevel and `plotPowerSpectrum`
  Confidence -> Level; `arma2psd` NFreq and `psd2arma` NFFT -> NFrequencies.
- **New options.** `correlate` MaxLag and `binnedMap` EdgesA/EdgesB by name
  (the positional forms stay); `tsPacf` MakePSD by name; `mask` CrnPreset.
- **New fields beside the old ones.** `fill` info.maxGapDuration and
  gaps.window; `noise` lagSeconds; `checkAlignment` lagSeconds; `crossval`
  info.buffer; qc `noiseSigma`, `screen` info.impulsesSkipped,
  `detectTemplates` info.perClass, templateClasses, templateClassOfEvent;
  `arma2acv` info.integralTimescale; `spec2acv` and `synthTimeSeries`
  info.variance; `allanVariance` info.level; `powerSpectrum` fapLevels.power
  and .amplitude; `psd2arma` OrderInfo always carries rmsErrDb and aic.
- **Help and comments.** Stale texts corrected (run on report, fill
  "reference", the Yule-Walker and penalty comments, the Seed help of
  synthTimeSeries, the pairwise-ACF claim of tsLjungBox, the contentHash byte
  stream, the FAP formula, the "centred" detrend); units of every lag and gap
  stated (seconds or samples); one meaning of `Sided` "two"; the README quick
  start no longer masks twice; long functions split with the expressions
  unchanged; built-in names no longer shadowed.
- **Confirmed defects (tested, fixed).**
  - `spectral.spec2acv` with Sided "two" on a grid without negative
    frequencies folds the level, so `arma2psd(Sided="two")` -> `spec2acv`
    gives the variance (it gave half).
  - `spectral.powerSpectrum` reads an int64 time vector as GPS ns (it read
    seconds, off by 1e9).
  - `spectral.synthTimeSeries` refuses unsorted frequencies
    (`:unsortedFrequencies`).
  - `spectral.psd2arma` "tol" order search: the score floor is relative to the
    target, so the chosen order meets Tol in the reported metric.
  - `tsmodels.tsCheckResiduals` on an exact-ML fit with d > 0 aligns obs with
    resid (it failed with a size error).
  - `tsmodels.tsLjungBox` keeps inner gaps, so the ACF is pairwise as
    documented (it joined the samples across a gap).
  - `tsmodels.tsForecast` refuses alpha outside (0, 1) (`:badAlpha`);
    `tsFitSarima` refuses Inf in a complete series; `tsAcf` and `tsLjungBox`
    refuse a series without an observed sample (`:noData`); `tsAutoArima`
    refuses with `:noFit` when no order fits.
  - "yw" fits: BIC counts the n - p likelihood terms, and the p leading
    residuals are not innovations in tsCheckResiduals and the forecast
    bootstrap.
  - `internal.contentHash` length-prefixes struct field names, which could
    alias. Every stage-cache key of 2.2.1 misses once; the NetCDF dataset id
    and the manifest config hash change for the same data.
  - `qc.detectImpulses`/`detectTemplates` warn on a zero robust scale
    (`:zeroScale`), `detectTemplates` on a grid that is not 1 Hz
    (`:notOneHertz`); `qc.eventTable` checks its times (`:inputTime`).
  - `mask` uses the caller's CRN preset (run passes `cfg.crn.preset`); a Soe
    table needs no `line` column; `exportNetcdf` keywords follow the mission;
    UTC epochs are exact to the nanosecond (they were off by about 1e-7 s).
  - `run` checks Statistic and Loss are function handles (`:inputHandle`).
- **Not changed.** `timeSeriesPreparationCiGate` (its findings follow in their
  own PR, by the rule on gate changes); option names whose rename the review
  did not settle (listed in HANDOVER).
- **Tests.** TestReadabilityStages (21), TestReadabilityQc (17),
  TestReadabilityTsmodels (17), TestReadabilityRoot (13),
  TestReadabilitySpectral (21); TestHelpExamples 73 -> 78. Fast tier 738 ->
  832.

## 2.2.1 — 2026-12-04

PATCH: the gate refuses a test file that MATLAB excludes from the suite.

- **`timeSeriesPreparationCiGate`** raises
  `timeSeriesPreparation:timeSeriesPreparationCiGate:excluded` before any test
  runs when `TestSuite.fromFolder` warned that it excluded a file (the
  warnings in the log name each file). Before, the exclusion was a warning, and run
  47436128938 counted 687 tests (737 predicted) as a complete run.
- **Tests:** `TestCiGate/excludedClassIsRefused` (fault injection: a class with
  an unbalanced block beside a passing one). Fast tier 737 -> 738.

## 2.2.0 — 2026-12-04

The fixes of the numerics review of 2.1.0 (owner, 2026-12-04: "Fix the four
Critical findings first and then all other findings"). MINOR: new options and
error identifiers; numbers change where the review found them wrong. The record,
finding by finding, is in HANDOVER ("Numerics review fixes, release 2.2.0").

- **Critical.** `spectral.arma2acv` keeps b(1) in the MA polynomial (N-001);
  `spectral.synthTimeSeries` normalises b and a by a(1) (N-002);
  `tsmodels.tsFitArima`/`tsFitSarima` map the MA starting values with the
  right sign, so invertible MA models outside the old region are reachable
  (N-003); `qc.detectJumps` defers PELT pruning by MinSegment and returns the
  exact optimum (N-004).
- **tsmodels.** Standard errors: mu step scaled by sigma, Hessian stencil kept
  stationary (N-005, N-006); gap mask aligned to the differenced series
  (N-007); CSS option `Condition`, common conditioning in `tsAutoArima` and
  `tsAutoSarima` so information criteria compare (N-008); nObs from the used
  samples (S-002); bootstrap pool and residual diagnostics without the CSS
  zeros (N-016, S-003); exact models forecast from the Kalman state (S-004);
  closed-form and `gammainc` p-values (S-001); integer input as double
  (S-008); constant data refused (R-008); MaxLag 0 (R-010); steady Kalman
  gain for speed (P-001).
- **spectral.** `spec2acv` Rstd credits smoothing and resampling (N-010);
  `powerSpectrum` Welch EDOF with overlap (N-013), duplicate times refused and
  detrend about t(1) (R-014); `arma2psd` info.variance one-sided (N-014);
  `synthTimeSeries` DC/Nyquist bins (N-015); `allanVariance` in double about
  the mean and with Riley's N - 2m + 1 terms (R-007, S-006);
  `internal.dlyap` refuses an unstable T (R-011).
- **qc.** `detectJumps`: exact slope-jump sigma (N-009), zero-MAD fallback
  (N-017), Inf as gap (R-004), option `MaxSegment` (default Inf, exact; P-002);
  `hampel`: a zero sigma flags nothing (R-003), corrected false-alarm rate
  (N-011); `screen` option `HampelMinSigma` and Config `qc.hampelMinSigma`
  (default 0); `detectImpulses`: MAD over the evaluable samples (N-018), Inf
  as gap; `detectTemplates`: Inf as gap, score claim corrected (N-019).
- **Arc tools.** `fill`: filled samples count as present (R-001), `tooShort`
  and `singularCovariance` (R-002, R-015); `crnApply` and `align`: filled
  samples are no support (L-005), derivatives subtract the window centre
  (S-005); `crnKernel` ddF sums to 0 (N-012); `mask:emptyArc` (R-009);
  `correlate` warns `nEffInvalid` (R-012); NBoot >= 2 (R-013);
  `checkAlignment` claim qualified (L-004).
- **Tests.** `TestNumericsReview` (50 tests, each against an independent
  oracle); `TestSigtoolsEquivalence` lists the deliberate departures from
  sigtools v1.3.1 with their tolerance. Fast tier 692 -> 737.
- **Not changed:** S-007 (documented); `run` keeps detectJumps exact
  (MaxSegment Inf) pending the owner's decision on P-002.

## 2.1.0 — 2026-12-01

The pool as downloaded (owner, 2026-12-01: "The code shall be able to deal with
the data download as is. No unzipping or sorting shall be required."). MINOR: no
public signature changes; the pool layout setup and the realdata tests expect
changes, and the realdata tests need gracefoReading 2.2.0. New layout only: the
unpacked day folders are not read (no fallback).

- **`docs/DATA_POOL.md`** sections 1 to 5 word for word from the convention of
  2026-12-01 (every file stays as downloaded; AEI LRI1B v54 the only AEI
  release). Section 6: the Level-1A/1B days are the daily archives in their year
  folder (`GRACEFO/L1B/RL04/<yyyy>/gracefo_1B_<yyyy-mm-dd>_RL04.ascii.<noLRI|LRI|ACX>.tgz`,
  `GRACEFO/L1A/RL04/<yyyy>/gracefo_1A_..._RL04.ascii.<noLRI|LRI>.tgz`,
  `GRACE/L1B/JPL/RL02/<yyyy>/grace_1B_<yyyy-mm-dd>_02.tar.gz`), with a column
  "Files, as downloaded".
- **`internal.dataCatalogue`** rows are year folders; new fields `files` (the
  names as downloaded) and `glob`. **`internal.poolReport`** counts a product as
  present only when a file named like `glob` is in its folder (an unpacked day
  folder is `[missing]`) and prints the file names for a missing one.
  `setupTimeSeriesPreparation` says when gracefoReading has no `poolFiles`.
- **Realdata tests** take their Level-1A/1B files through the new helper
  `tests/poolDayFile.m`, which calls `gracefoReading.poolFiles`: extracted into
  `<pool>/cache/gracefoReading/`, reused while the archive is unchanged; a
  missing archive makes the test incomplete, one that cannot be opened fails it.
- **Tests:** new `TestPoolDayFile` (5, fast: archives built with `tar` from two
  excerpts in a temporary pool; members found and read, cache reused and
  renewed, `gracefoReading:poolFiles:unreadableArchive`, `Missing`, the unpacked
  day folder not read). `TestPoolReport` +2: `globMatchesItsFiles`,
  `unpackedDayFolderIsMissing` (the fault injection of the new probe, with its
  healthy twin); the section 6 comparison covers the new column. Fast tier
  678 -> 685.
- **`tests/data/make_excerpts.m`** cuts from the archive members;
  `SOURCES.json` `source` names the archive and the member. The committed
  excerpts keep their day folders below `excerpts/` (the record).
- **CI:** gracefoReading sibling v1.3.0 -> v2.2.0 (the first with `poolFiles`).
- **Docs:** GUIDE rev 1.19; REFERENCES R-8 and GUIDE D-6 name AEI LRI1B v54.

## 2.0.2 — 2026-11-30

Cleanup after the user-provides-data rollout (toolboxInstaller
`docs/rollout/CLEANUP_PROMPTS.md`, owner 2026-11-30). PATCH: no public
interface changes; the fallbacks announced in 1.8.0 for one release are removed.

- **`READING_DATA_POOL` is no longer read.** `internal.dataPool` resolves the
  pool only from the `DataPool` argument, `DATAPOOL` and the preference
  `astrobayer/dataPool`; otherwise `timeSeriesPreparation:dataPool:notSet`.
  The warning `timeSeriesPreparation:dataPool:deprecatedVariable` is gone.
  `TestDataPool/oldVariableWarns` is now `oldVariableIsNotRead` (the old
  variable alone gives `notSet`); `preferenceWinsOverOldVariable` is now
  `preferenceWinsWithOldVariableSet`.
- **`timeSeriesPreparationCiGate(Suite = "unit")`** hides only `DATAPOOL`;
  `TestCiGate/unitTierHidesThePoolVariables` is now
  `unitTierHidesThePoolVariable`.
- **The 1.7.0 pool folders are no longer read** by `TestIntegrationRealData`
  (GRACE RL02 directly in `GRACE/L1B/JPL/RL02/<yyyy>/`, ITSG at
  `<pool>/GRACEFO-1/`); only the folders of `DATA_POOL.md` section 3.
- **CI: ci-actions v1.6.0** for audit, docs, release and the shared local
  workflow, which passes the organisation variable `DATAPOOL` (renamed from
  `READING_DATA_POOL`). `ci.yml` no longer copies the old variable into
  `DATAPOOL`: it keeps `DATAPOOL` for tier realdata or all (refused when
  empty) and empties it for unit and speed.
- **Docs:** `DATA_POOL.md` sections 1 to 5 match the revised convention of
  2026-11-30 word for word (owner "documents it"; `referenceSystem.downloadData`
  the one download function); GUIDE rev 1.17; README, `REFERENCES.md`.

## 2.0.1 — 2026-11-29

The three items 2.0.0 left open. PATCH: no public interface changes.

- **The fast tier no longer reads the pool variables.** For `Suite = "unit"`,
  `timeSeriesPreparationCiGate` unsets `DATAPOOL` and `READING_DATA_POOL` for
  its run and restores both when it returns. The organisation variable
  `READING_DATA_POOL`, which CI passes to every run, no longer prints its
  deprecation warning at the start of a pull request's run. A fast test that
  reached for the pool through a variable would now be incomplete instead of
  quietly green. The other tiers see both variables as before. New test
  `TestCiGate/unitTierHidesThePoolVariables`.
- **`TestDataPool` no longer writes the user's `matlabprefs.mat`** (plan
  section 4.9). `internal.dataPool` takes a new option `Preference`, which
  stands in for the preference `astrobayer/dataPool` (`missing`, the default,
  reads the real one). The tests of the order pass it instead of
  `setpref`/`rmpref`. A new test reads the real preference without changing
  it, and the class checks at teardown that `matlabprefs.mat` is unchanged.
- **The speed tier has run** (it was not run for 2.0.0): 81 + 0 + 0 = 81;
  details in `HANDOVER.md`.

## 2.0.0 — 2026-11-29

Nothing downloads; the user provides the data (plan `PLAN_USER_DATA_LEAN_CI.md`
of 2026-11-29, toolboxInstaller, approved by the owner). MAJOR: setup options are
removed.

- **`setupTimeSeriesPreparation`** no longer downloads the test data (15 sources,
  2 069 MB). The options `TestData`, `Sources` and `Downloader` are removed;
  passing one raises `timeSeriesPreparation:setupTimeSeriesPreparation:removedOption`.
  The warnings `...:noDataPool`, `...:testDataDownload`, `...:testDataDigest`
  and `...:testDataMissing` are gone, and so is the output field
  `info.testData`. New: setup checks the pool and prints, per product, `[ok]`
  or `[missing]`, the folder below the pool and the owner whose
  `docs/DATA_POOL.md` section 6 says where to download it (`info.data`).
  Missing data never make it fail.
- **New internal functions**: `internal.dataCatalogue` (the products, folders,
  owners and the tests that read them; the same table as `DATA_POOL.md`
  section 6, kept in step by `TestPoolReport`) and `internal.poolReport` (the
  message).
- **Tests in three tiers** (`timeSeriesPreparationCiGate(Suite = ...)`):
  `"unit"` (fast, every pull request, committed data only), `"realdata"` (tag
  `realdata`, the full days in the pool) and `"speed"` (tags `speed` and
  `extended`); `"all"`. `Suite = "extended"` is now `"speed"`. CI: the
  `workflow_dispatch` input `tier` replaces `extended`; the MATLAB job has
  `timeout-minutes: 8` on a pull request.
- **Excerpts**: `tests/data/excerpts/` (17 files, 3 956 204 bytes = 3.77 MiB) cut by
  `tests/data/make_excerpts.m` from the GRACE-FO Level-1B days of the defect
  catalogue and the classic GRACE day 2008-07-02 (NASA data policy, no
  restriction on reuse). `tests/data/SOURCES.json` is now their provenance
  record (schema 2). `TestDefectCatalogue`, `TestTemplates/realThrusterDay`
  and `TestIntegration/classicDaysEndToEnd` read them; their full-day twins
  `TestDefectCatalogueRealData`, `TestTemplatesRealData` and
  `TestIntegrationRealData` are `realdata`. `TestIntegration/realDayAgainstItsg`
  moves to `TestIntegrationRealData` (a full day, and the ITSG licence states
  no redistribution terms); `TestCrnVerification` is also `realdata`.
- **Moved to the speed tier** (tag `extended` added, each slower than 10 s on
  A8): `tsmodelsTest/fitAlwaysStationary`, `tsmodelsTest/wrappersMatchCore`,
  `tsFitSarimaTest/exactMLRecoversSeasonalAR`, `TestCampaign/parallelEqualsSerial`,
  `TestReport/exportWritesFiles`, `TestReport/campaignIndex`,
  `tsmodelsExtraTest/bootstrapForecastNonSeasonal`,
  `tsmodelsExtraTest/highOrderStaysInRegion`. No tolerance changed.
- **Removed**: `tests/TestSetupTestData.m` (the download it tested is gone).
  `TestDataSources` checks the excerpts against their record instead.
- `DATA_POOL.md` sections 4 and 5 carry the plan's text (one documenting
  toolbox per product; what a setup does), section 6 the catalogue.

## 1.8.0 — 2026-11-28

The data pool convention (the owner, 2026-11-28; `docs/DATA_POOL.md`):
toolboxInstaller is deprecated, each toolbox's own setup does the whole
installation, and every toolbox resolves and lays out the pool the same way.

- **`timeSeriesPreparation.internal.dataPool`** (new), the one resolver: the
  `DataPool` argument, `DATAPOOL`, the preference `astrobayer/dataPool`,
  then `READING_DATA_POOL` for one release with the warning
  `timeSeriesPreparation:dataPool:deprecatedVariable`; with none, the error
  `timeSeriesPreparation:dataPool:notSet`. `tests/dataPoolRoot.m` asks it.
- **`setupTimeSeriesPreparation(DataPool = ..., TestData = true)`**:
  `DataPool` is saved as the preference `astrobayer/dataPool`; `TestData`
  (default **on**) downloads the missing sources of `tests/data/SOURCES.json`
  (15 sources, 2 069 MB), printing the size first, checking each download's
  SHA-256, unpacking day archives into their day folders and keeping `.gz` as
  downloaded; never overwrites; without a pool a warning
  (`...:noDataPool`) and a skip. Warnings `...:testDataDownload`,
  `...:testDataDigest`, `...:testDataMissing`. New output fields
  `info.dataPool`, `info.testData`. `Sources` and `Downloader` let the tests
  inject a stub. gracefoReading has no `fetchL1b` on main yet, so the fetch
  is this toolbox's own, into the owners' folders.
- **Folders**: GRACE RL02 gets its day folder
  (`GRACE/L1B/JPL/RL02/2008/2008-07-02/`); the ITSG file moves to
  `ITSG/operational/GRACEFO-1/nonConservativeForces/2020/` and stays `.gz`.
  The tests read the 1.7.0 folders for one release; nothing is moved.
- `TestDataSources`: the layouts are the convention's folders; a source the
  setup cannot place (an archive over two folders, a `.gz` not stored as
  downloaded) is a finding (+2 robustness tests).
- New tests `TestDataPool` (contract 3, robustness 2) and `TestSetupTestData`
  (contract 4, robustness 4); the gate, `TestSetup` and `TestSigtoolsDemos`
  pass `TestData = false`.
- `docs/DATA_POOL.md` (convention sections 1-5 verbatim, section 6); GUIDE
  rev 1.14 (section 5).

## 1.7.0 — 2026-11-28

`setupTimeSeriesPreparation` saves the path (the owner's request,
2026-11-28): toolboxInstaller offers a "Save path (savepath)" tick box for
this toolbox, as for geoMap and referenceSystem, and passes it by name.

- **`setupTimeSeriesPreparation(Save = true)`**, `(1,1) logical`, default
  `true`: after the path is set, including the `GracefoReading` folder,
  `savepath` writes it. A nonzero status or an error of `savepath` is the
  warning `timeSeriesPreparation:setupTimeSeriesPreparation:savepath`,
  never an error; the session's path stays set. New output field
  `info.saved`. `Save = false` is the previous behaviour.
- `timeSeriesPreparationCiGate` and `TestSigtoolsDemos` call it with
  `Save = false`: no test writes the user's `pathdef.m`.
- **`tests/TestSetup.m`** (contract 3, robustness 2), against a stub
  `savepath` that a fatal assertion checks before setup runs.

The pull-request gate runs the unit tests only (the owner's decision,
2026-11-14). The A8 runs of that day measured the suite at 37 minutes, of
which 30 were 76 tests that are benchmarks or one-time checks; one of them,
`TestQcEquivalence/screenTwofold`, took 679 s on its own.

- **`timeSeriesPreparationCiGate(Suite = ...)`**: `"unit"` (default, what a
  pull request runs) leaves out every test tagged `speed` or `extended`;
  `"extended"` runs only those; `"all"` both.
- **Scope tag `extended`** (`TestTagPolicy` allows it beside a category,
  never alone; two planted tests): the X-05b port equivalence
  `TestQcEquivalence`, the legacy import `TestSigtoolsLegacy`, the demo runs
  `TestSigtoolsDemos`, the V-1 verification `TestCrnVerification`, and the
  three statistical recovery studies over 60 s (`tsmodelsTest/
  autoSelectsTrueOrder`, `higherOrderRecovery`,
  `tsmodelsExtraTest/arma21RecoveryMultiSeed`). Categories unchanged.
- **CI**: no run after the merge (no push trigger); a manual run with the
  input `extended` runs the extended suite.
- Predicted: unit 663 tests (670 of the 737 measured, minus 9 `speed`, plus 2
  policy tests), extended 76. With `TestSetup`: unit 668.

## 1.6.0 — 2026-11-09

The repository owns its test-data list (the owner's request, 2026-11-09).
Until now toolboxInstaller's registry (`registry/timeSeriesPreparation.json`,
`tests.data.sources`) named the third-party files the real-data tests read
from the DATAPOOL, and nothing tied that list to the tests. The installer
reads it from this repository from now on.

- **`tests/data/SOURCES.json`** (new; `tests/data/samples/` unchanged):
  `{"schema": 1, "sources": [...]}`, the registry array copied verbatim
  (Python `json.load` / `json.dump`, indent 2, UTF-8, LF). 15 sources,
  26 files: GRACE-FO L1B RL04 days of 2020-01-02 … 2020-07-12, L1A
  ACT1A of 2020-01-02, classic GRACE RL02 ACC1B/THR1B of 2008-07-02 and
  the ITSG non-conservative forces of 2020-01-02; each with `url`,
  `files` (relative to the DATAPOOL root), `MB`, `sha256`, `licence`,
  `licenceText`, `description`.
- **`tests/TestDataSources.m`** (contract 5, robustness 4): the file parses
  at schema 1; every entry is complete (unique ids, https, MB > 0,
  sha256 64 hex, relative paths); every file sits in a folder the pool
  tests look in; every file's product and date are named by a test that
  calls `dataPoolRoot`; every day such a test names with literal
  arguments (`readDay` / `dayFile`) is listed. No pool, no download.
  Limitation: names a test computes (`TestCrnVerification`'s `poolFile`)
  are checked in one direction only.
- `.github/workflows/ci.yml`: comments only - `DATAPOOL` first,
  `READING_DATA_POOL` (which the workflow still passes) as the fallback.
- GUIDE rev 1.13 (section 5). No toolbox function changes; tests 728 → 737.

## 1.5.2 — 2026-11-08

The owner's data pool rule (2026-11-08, toolboxInstaller
`docs/DATA_POOL.md`): the pool root is `DATAPOOL`, then
`READING_DATA_POOL` (the older name, still honoured, never required).
This toolbox downloads nothing; only the tests read the pool.

- The five reads of `getenv("READING_DATA_POOL")` in `TestCrnVerification`,
  `TestDefectCatalogue`, `TestIntegration` (two) and `TestTemplates` go
  through one helper, `tests/dataPoolRoot.m`: `DATAPOOL`, else
  `READING_DATA_POOL`; with neither the test is incomplete, as before,
  and the message names both variables. The layout below the root is
  unchanged.
- GUIDE (rev 1.12) and `docs/references/REFERENCES.md` name the order.
  CI keeps passing `READING_DATA_POOL`, a valid fallback.
- No toolbox function changes; the test count stays 728.

## 1.5.1 — 2026-11-07

Q12 agreement test, found by running the suite through toolboxInstaller,
which installs lsqvce's newest release (v7.0.1) where CI pinned v6.1.3.

- **Q12** `TestLsqvceAgreement/psdToAcvAgrees` asserted that `spec2acv`
  and lsqvce's `psd2acv` agree to 1e-12 r(0) because both were the
  trapezoid. Since lsqvce v6.6.2 `psd2acv` integrates the piecewise-linear
  interpolant of S exactly against the cosine, and with v7.0.1 both cases
  failed by up to 6.6e-6 of r(0), growing like lag^2. Each kernel is now
  held to the exact AR(1) autocovariance phi^k / (1 - phi^2): `spec2acv`
  to 1e-12 r(0) (measured 5.7e-14), `psd2acv` to the derived bound
  (df^2/12) * integral |S''| df (measured at 0.66 and 0.61 of it), the two
  to the sum. No toolbox function changes; the test count stays 728.
- CI's test-only lsqvce pin moves v6.1.3 → v7.0.1.

## 1.5.0 — 2026-10-20

ACH1B release (X-19, issue #73). Found by NonGravForces N-10b, which
compares GRACE-D calibrations on ACT1B and ACH1B and had to label its
ACH1B arcs "ACT1B" to prepare both alike.

- **X-19** `Config(arc)` gives GRACE-FO's hybrid transplant ACH1B (the
  .ACX archives, GRACE-D; V-16) ACT1B's preset: `crn.preset` "ACC",
  `unc.minWeightFraction` 0.5, `mask.removeBits` [5 6 7]. Before, it had
  none, so `run` prepared it unlike ACT1B. Its RL04 header has ACT1B's nine
  columns and units, the same eight `qualflg` meanings word for word and
  residuals "from non-CRN-filtered value" (1 Hz CRN output);
  `TestConfig/ach1bPresetFromHeader` reads the real ACH1B and ACT1B
  extracts and asserts each of these facts and the preset. `report` still
  draws noiseReference for ACT1B/ACC1B only.

## 1.4.0 — 2026-09-28

Classic GRACE release (X-13). Classic arcs need gracefoReading 1.3.0 or
later for their units and flag meanings.

- **X-13** classic GRACE (issue #16). Classic arcs carry units and `qualflg`
  meanings from gracefoReading 1.3.0, taken from JPL D-22027 v1.3 chapter 6;
  CI moves to that tag. `Config`: ACC1B of mission GRACE removes bits 5–7
  (filled data, 4.3.2), as ACT1B does; classic KBR1B keeps the KBR1B
  preset; GRACE-FO ACC1B removes none. `TestIntegration/classicDaysEndToEnd`
  runs ACC1B and THR1B of A and B, 2008-07-02, through `run` with QualFlags
  and Thrusters. `TestCrnVerification` reads CLK1B through
  `gracefoReading.readL1b` (v1.2.0 reads it) instead of its own parser.
  V-8 closed. The CRN span of classic ACC1B stays open (V-1): ISDC serves no
  classic Level-1A (scan PR #69).

## 1.3.0 — 2026-09-27

Report and verification release (X-11, X-12).

- **X-12** V-1 closed: `TestCrnVerification` rebuilds JPL's Level-1B chain
  from the GRACE-FO Level-1A files of C and D, 2020-01-02. The chain maps the
  ACT1A tags from OBC to receiver time (TIM1B) and on to GPS time (CLK1B),
  resamples them to 0.1 s and applies `crnApply` with `crnKernel("ACC")`.
  The result equals ACT1B to 2e-6 … 2.5e-5 relative rms per axis; the bar is
  2e-3. Tf 70.7 s (classic GRACE handbook) misses and is refuted. The
  Level-1A days live in the DATAPOOL, downloaded by the CI runner. Found:
  gracefoReading v1.1.0 cannot read CLK1B (`readL1b:noTime`), so the test
  parses it itself.

- **X-11** `report` draws four figures from a run result: series with
  layers, gaps and fills; the QC events; the residual PSD against the
  noise model and noiseReference; alignment and correlation. A panel
  whose stage did not run says why. With ExportTo it writes PNGs (200 dpi)
  and one self-contained HTML page (summary, skipped stages, events,
  provenance, embedded images). For a campaign result it writes one page
  per day and index.html. It is tested for its contract and for speed
  (under 10 s per figure); no pixel reference is kept.

## 1.2.0 — 2026-09-26

Exchange release (GUIDE section 7: X-17 → X-18 → v1.2.0).

- **X-18** CF/ACDD NetCDF export: `exportNetcdf` writes an arc, its
  residual and its QC events as NetCDF-4 with Conventions
  "CF-1.12, ACDD-1.3". Time is int64 GPS nanoseconds with
  `units_metadata = "leap_seconds: none"` (owner's choice; CF 1.13 has
  since withdrawn that attribute in favour of the calendar "tai"). Layers
  are CF flag bits and events are coded flags. The PROV-O graph of the
  arc's provenance is written as JSON-LD both in the file and in a
  `.prov.jsonld` sidecar (new `internal.provJsonLd`). `readNetcdf`
  returns the file bit for bit. `Config.export` holds the creator and the
  other dataset metadata; there is no default creator. `cfg.run.format`
  is "mat", "netcdf" or "both"; a campaign writing NetCDF without a
  creator refuses. The campaign summary gains `netcdf` and
  `netcdfSha256`, and the manifest (schema 2) gains a DataCite 4.7 block.
  Arc has `SchemaVersion` "2" with saveobj/loadobj: arcs saved by 1.1.0
  load unchanged and unknown versions refuse. Day files carry
  schemaVersion "2".
- **X-17** QC template bank: `qc.templateBank` holds the empirical
  thruster stacks of the GRACE-FO ACT1B residual (C and D, lags -60..60 s,
  two months of the DATAPOOL, scan PR #62); `qc.detectTemplates` finds
  them in a 3-axis residual with a matched filter and a robust score (8
  sigma), assigns THR1B firings within 5 s and returns one mask per
  class. `Config.qc.templates` (false) lets `run` add the stage
  "templates" after qc, the layer "tplThruster" and
  `diagnostics.templates`. Magnetorquer is left to N-11, the heater is
  deferred (no key series in L1B RL04), broad z-spikes are ignored.

## 1.1.0 — 2026-09-26

Campaign release (GUIDE section 7: X-14 → X-16 → X-15 → v1.1.0).

- **X-15** campaign mode of `run`: an Arc array runs every arc through the
  stages with seed cfg.run.seed + k - 1; a refusing arc keeps its
  MException and the campaign continues. Reference, Thrusters and (as
  cells) QualFlags, Eclipse, User and Design may be given per arc. The
  arcs must share one L1B release unless cfg.run.mixedRelease is set.
  cfg.run.parallel runs the arcs in `parfor` when a pool can be used
  (equal to serial). With cfg.run.outDir, each arc's result is a MAT v7.3
  day file `<mission>/<satellite>/<yyyy>/<yyyy-mm-dd>.mat` and
  `manifest.json` records the campaign (software, dates, config hash,
  per arc source files, content hash, file SHA-256, status); existing
  files are kept unless cfg.run.overwrite is set. New
  `internal.fileSha256`.
- **X-16** QC speed, pure MATLAB, numbers unchanged: `qc.hampel` computes
  the moving median and the exact window MAD vectorised (`movmedian`,
  window blocks) instead of a per-sample loop; `qc.detectJumps` caches
  each PELT candidate's cumulative sums and F(tau) beside it (no gathers
  per step); `qc.detectImpulses` and
  `qc.screen` build their event bookkeeping once. Every output equals the
  X-05 port bit for bit (TestQcEquivalence); speed tests pin the ratio
  against the port.
- **X-14** stage cache of `run`: with `Config.run.cacheDir` set, crn, qc,
  noise and correlation keep their outputs under
  `<cacheDir>/<stage>/<key>.mat`. The key is the SHA-256 of the stage, the
  toolbox version, the inputs by content and the settings
  (`internal.contentHash`). `diagnostics.cache` and provenance report every
  hit, miss, rewrite or unsaved result. Stages with a function handle
  (bootstrap, crossval) are never cached. Off by default.

## 1.0.0 — 2026-09-25

First stable release (GUIDE section 7: X-10 → v1.0.0). The instrument level
is complete: every stage of CONCEPT 6.1 and the single point of access
`run`. NonGravForces N-02 and rangingPreparation L-03 can build on it.

- **X-10** integration tests (`TestIntegration`): ACT1B GRACE-C of
  2020-01-02 through `run` against ITSG nonConservativeForces, held to the
  V-4 thresholds (correlation >= 0.95 / 0.95 / 0.93; scales within 5 % of
  1.066 / 0.915 / 0.864) and to V-17 (band delay < 1 s on x and z); and a synthetic arc whose planted
  spikes, gap, noise level, bias and scale `run` recovers.
- V-17 (CONCEPT 9.3): ITSG `nonConservativeForces` is about 3 s late
  against JPL ACT1B and band-limited to about 10 mHz; the integration test
  moves the ITSG epochs and checks the band delay (x, z < 1 s). The scales
  are fitted in V-4's direction, ref = b + s * obs.
- CI: the `matlab` job's timeout is 60 min (O-6, PR #54).
- **X-05b** `qc`: help in this repository's template, errors raised with
  literal identifiers (catalogued once the `.github` follow-up lands),
  test tags spelled `vectorisation`; `internal.fail` removed. Numbers
  unchanged: `TestQcEquivalence` holds every output to the frozen X-05
  port, which `TestQcPort` holds to NonGravForces 0.12.0.
- `.github/` follow-up of X-05b (PR #56): `+qc` audited under the public
  template and documented; the catalogue lists 157 identifiers.
- **X-10** `run`: the instrument stages on one arc. Each stage runs when
  its input is given (a reference, mask sources, a noise order, a design,
  a statistic, drivers) and is otherwise listed with its reason in
  `diagnostics.skipped`; the result has exactly the fields `arc`,
  `reference`, `diagnostics`, `correlation`, `flags`, `config`,
  `provenance`. Each stage's result equals its direct call.
- **X-10** `Config`: every section has its fields; `qc` (qc.screen's
  options), `noise` (order, no default; method, maxLag, lags,
  welchAverages) and `run` (filterReference, not stated by default; seed).

## 0.2.0 — 2026-09-24

Second release (GUIDE section 7, Phase 2: X-05 → v0.2.0). Besides X-05 it
carries X-06, X-02, X-07, X-08 and X-09, merged after 0.1.0.


- `.github/` profile switch (PR #41): `+spectral` and `+tsmodels` are audited
  under the public help template and documented; the error catalogue lists
  94 identifiers, warnings included; their 29 help examples run in the gate.
- Release workflow: a merge whose `Contents.m` names an untagged version gets
  an annotated tag on the merge commit and a GitHub release
  (`ci-actions/matlab-release`, `mode: file`).
- CI checks out lsqvce `v6.1.3` as a test-only dependency (PR #43).
- **X-07** `bootstrap`: moving-block bootstrap of any statistic; one RNG
  substream per replicate, the seed derived from the stage name (FNV-1a),
  so results do not depend on worker count or stage order; automatic block
  length by Politis & White (2004) with the Patton et al. (2009)
  correction, pinned against Patton's reference code.
- **X-07** `crossval`: blocked (hv-block) cross-validation with a buffer of
  the automatic block length; rows outside each set are NaN.
- **X-07** `observability`: condition number, estimate correlations and VIF
  of a design before the fit; the minimum-data gate refuses an axis below
  `Config.unc.minWeightFraction` (0.5 in the ACC, KBR and LRI presets).
- **X-07** `noise`: ARMA(p,q) per axis by exact ML with gaps or through the
  Welch PSD, its autocovariance and a Ljung-Box check.
- **X-07** Q12: `TestLsqvceAgreement` holds `arma2acv`, `spec2acv`,
  `tsLjungBox` and `tsFitAR` to lsqvce's `armaACV`, `psd2acv`,
  `whitenessCorr`, `levinsonDurbin` and `whittle`.
- `Config.unc` (minWeightFraction, blockLength, nBoot, level, folds).
- **X-07** `noiseReference`: the reference noise-model library. It gives the
  LRI ranging requirement (Abich et al. 2019) and the KBR, LRI-laser and
  accelerometer ASD models of Darbeheshti et al. (2017), each read from the
  source page, with derivatives for rate and acceleration.
- **X-08** `fill`: reports the gaps of each axis (method `none`, the
  default) or fills interior gaps up to `MaxGap` by covariance collocation
  on the noise model's autocovariance (`collocation`), with the prediction
  sigma. The window is capped at the model's largest lag. Filled rows are
  flagged in `Arc.filled` through the new `Arc.fillSamples`. V-7 closed:
  the sigtools Kalman filter has no smoother. `reference` follows X-09.
- `Config.fill` (method, maxGap, window).
- **X-09** `drivers`: supplied driver series (β′, u, eclipse, space weather,
  THR1B counts, SNR) onto the arc's epochs by align's rule, names and units
  checked; no physics.
- **X-09** `correlate`: lagged correlation of Box–Jenkins pre-whitened
  residuals and drivers (the caller's ARMA model), Bartlett effective sample
  size, Fisher-z intervals at every lag and block-bootstrap intervals at
  chosen lags.
- `Config.drivers` (method, maxGap, maxLag).
- **X-09** `regressDrivers`: OLS of per-revolution parameters on demeaned
  drivers with a VIF gate (`Config.drivers.maxVif`, 10) and block-bootstrap
  sigmas.
- **X-09** `partialCorrelation`: partial correlations from the inverse
  correlation matrix, block-bootstrap sigmas.
- **X-09** `binnedMap`: mean, sd and count per bin of two coordinates, e.g.
  a residual over (β′, u).
- **X-05** CI: the `matlab` job receives `READING_DATA_POOL` for the D-9
  real-day tests; audit profile `qc-ported` (PR #51).
- **X-05** `qc`: NonGravForces.qc 0.12.0 (`3cc0123`) ported unchanged but for
  the namespace — `residuals`, `hampel`, `detectImpulses`, `detectJumps`,
  `eventTable`, `screen` — with its two test classes as the gate
  (`tests/qc`). Errors are now `timeSeriesPreparation:<unit>:<mnemonic>`
  through `internal.fail`; `internal.provenance` keeps the record's fields.
  `TestQcPort` holds every ported file to the SHA-256 of its original.
- **X-05** `mask`: one named removal layer per source — qualflg bits with
  the file header's meanings (presets remove the L1B fill flags and the
  KBR1B/LRI1B phase break; ACT1B clock-offset extrapolation and KBR1B
  time-tag bias correction are reported only), SNR below 0.5 of its median
  (KBR1B, LRI1B), THR1B firings and eclipse transitions ± half the CRN fit
  interval, TN-01 manoeuvre windows and caller-stated TN-01a windows, CRN
  edges at gaps (off by default), a user layer. `Config.mask` holds the
  presets.
- **X-05** D-9: `TestDefectCatalogue` checks the eight defect classes on
  their real days of 2020-01 and 2020-07 (DATAPOOL) and the three without
  a real instance synthetically.

## 0.1.0 — 2026-09-23

First release (GUIDE section 7, Phase 2: X-04 → v0.1.0). Downstream may start
NonGravForces N-04 and rangingPreparation L-00 → L-01 → L-04.

The tag `v0.1.0` sits on `7fe24f3`, the X-02 merge, not on the X-04 merge
`f969ecb`: it was created in the release UI after X-06 and X-02 had merged.
So 0.1.0 contains them too, and they are listed here. Tags are never moved
(GUIDE section 3).

- **X-06** `align`: the reference moved onto the observation epochs. Values
  at coinciding epochs are copied bit for bit, and pchip interpolation runs
  inside contiguous stretches only, so no hole is bridged and nothing is
  extrapolated; uncovered epochs become NaN and form the layer `alignGap`.
  Units are checked (CONCEPT 5.2): a mismatch or an unstated unit refuses.
- **X-06** `checkAlignment`: the normalised cross-correlation lag over
  ±60 s, refined below the grid step, with the verdict "aligned" (≤ 1 s),
  "offset", "gross" or "undetermined" and a warning for the last three.
  It never shifts a series (v3 F2).
- **X-06** `Config.align` (`method`, `maxGap`, `maxLag`, `threshold`);
  `internal.resampleOnto`, the resampling rule both functions share.
- **X-02** sigtools conventions, numbers unchanged (bit for bit against the
  v1.3.1 archive, `TestSigtoolsEquivalence`): `arguments` blocks, prefixed
  error identifiers, template help, tagged tests, one Lyapunov solver
  `internal.dlyap`. **Breaking:** the plotting is split out of the compute
  functions:
  - `plotPowerSpectrum` becomes `powerSpectrum` (one series per call, peaks
    in the result) plus a drawing-only `plotPowerSpectrum(spec)`;
  - `allanVariance` loses `doPlot` and gains `plotAllanVariance`;
  - `psd2arma` loses `Display` and gains `plotPsd2armaFit`;
  - `tsCheckResiduals` no longer draws; `plotResiduals` does.
- **X-04** `crnKernel`: the CRN-class digital filter of the GRACE L1B ATBD
  (JPL D-27672, App. B) as printed — the power N_c on each passband term,
  normalised at f0, DC gain 1 + 1.1e-7 (ACC) — with derivative kernels;
  presets `"ACC"` and `"KBR"`, `"LRI"` refused until V-2. Pinned against an
  independent NumPy transcription of the page (ORC-1).
- **X-04** `crnApply`: the convolution evaluated only at the output epochs,
  bit-identical to full rate and to piecewise evaluation; NaN and layer
  `crnWindow` wherever the window is incomplete.
- **X-03** `Arc` (int64 GPS-ns container, layers, provenance, one-release
  rule), `Arc.derive`; `Config` with nine strict sections, `crn.preset`.
- **X-01** sigtools v1.3.1 as `+spectral` and `+tsmodels`, unchanged but for
  namespace qualifiers (checked against the archive on every run); demos.
- **X-00b** skeleton, CI (`audit`, `matlab`), shared audit and documentation
  generator, test-tag policy, layering test, optional gracefoReading.
