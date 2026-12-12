# GUIDE — building the GRACE/GRACE-FO preprocessing chain, step by step

**Revision 1.21 · 2026-12-11 · written with Claude Opus 5 (Anthropic) for Matthias Weigelt**

Rev 1.21: one setup and one test entry point (3.0.0, ci-admin CI_GUIDE D-28): `setup_timeSeriesPreparation` saves the path, reports gracefoReading and prints the data instructions, and inspects a `DataPool` only when given; `runTest_timeSeriesPreparation(tier)` with tiers `fast` and `deep` replaces `timeSeriesPreparationCiGate(Suite = ...)`; no preference is read or written; paths are absolute (a file to read may be a bare name on the MATLAB path). Sections 2 and 5.

Rev 1.20: every repository's static audit runs on A8 inside its one local job (ci-actions matlab-local v2.0/v2.1, input `script`), and the only required check is `local / MATLAB local` (owner, 2026-12-09: as few GitHub-hosted minutes as possible); this repository runs the shared audit and generator from a sibling checkout of ci-actions at the same tag (2.3.2). The table of section 2 below keeps its commands; its last column is superseded by that one check.
Rev 1.19: the pool holds every file as downloaded (`docs/DATA_POOL.md` sections 2 and 3, revision of 2026-12-01; 2.1.0): the Level-1A/1B days are the daily archives in year folders, read by the realdata tests through `tests/poolDayFile.m` and `gracefoReading.poolFiles` (gracefoReading 2.2.0); unpacked day folders are not read; AEI LRI1B v54 is the only AEI release; section 5.
Rev 1.18: the other repositories' rows of section 2's CI table and A2 follow the rollout: every CI reads the organisation variable `DATAPOOL` (ci-actions v1.6.0); no repository-level pool variable remains; NonGravForces' siblings; rangingPreparation not yet created.
Rev 1.17: ci-actions v1.6.0 passes the organisation variable `DATAPOOL` (renamed from `READING_DATA_POOL`), which `ci.yml` keeps for the realdata and all tiers; `READING_DATA_POOL` and the 1.7.0 pool folders are no longer read (2.0.2); section 2 table, A2 and section 5.
Rev 1.16: CI hands the pool to MATLAB as `DATAPOOL` for the realdata and all tiers only, and unsets `READING_DATA_POOL` in every tier (owner, 2026-11-29); section 2 table and section 5.
Rev 1.15: nothing downloads (plan PLAN_USER_DATA_LEAN_CI, 2.0.0): setup prints the data catalogue with `[ok]`/`[missing]`; the fast tier (every PR) reads only `tests/data/excerpts`; tiers `realdata` and `speed` run on dispatch (`timeSeriesPreparationCiGate(Suite = ...)`); see "Which files the tests need".
Rev 1.14: the data pool convention of 2026-11-28 (`docs/DATA_POOL.md`): pool root `DataPool`, `DATAPOOL`, preference `astrobayer/dataPool`, then `READING_DATA_POOL` for one release; `setupTimeSeriesPreparation` downloads the test data itself; GRACE RL02 day folders, ITSG below `ITSG/operational/` (section 5). Rev 1.13: timeSeriesPreparation's test-data list is `tests/data/SOURCES.json`, which toolboxInstaller reads (section 5). Rev 1.12: the data pool root is read as `DATAPOOL`, then `READING_DATA_POOL` (owner's data pool rule, 2026-11-08; section 2 table and section 5). Rev 1.11: timeSeriesPreparation tags and releases through its release workflow (section 3); its `v0.1.0` recorded as an anomaly. Rev 1.10: X-01 and X-03 run as one batch PR (owner, 2026-09-22); Phase 1 row updated. Rev 1.9: timeSeriesPreparation's static audit command and CI contexts measured at X-00b (section 2). Rev 1.8: tier B defined correctly (MATLAB through CI); N-02 waits for lsqvce#110. Rev 1.7: Phase 0 complete (lsqvce v6.1.0 released). Rev 1.6: Stage C done — the register exists, local copies live in the DATAPOOL, V-items closed in CONCEPT 9.3. Rev 1.5: D-4/D-6/D-7/D-8 sources named by the owner, D-10 from ZARM (owner-approved); rangingPreparation issues in Appendix A. Rev 1.4: Stage B follows the owner's real DATAPOOL layout; `READING_DATA_POOL` is the DATAPOOL root (owner decision 2026-09-19); D-1 corrected; the runner tools. Rev 1.3: step 11 is yours (the token cannot mark a PR ready); A3 step 6 recorded as done (#15 merged with a merge commit); new standing rule on merged branches; timeSeriesPreparation issue numbers in Appendix A. Rev 1.2: lives in timeSeriesPreparation `docs/` since X-00a; the X-00a PR is named by role, not by number. Rev 1.1: the current GitHub token stays (owner decision 2026-09-18: one user, private repositories); A1 now only checks that it reaches the new repositories.

This file is the **only authority for the order of work and for every
procedure**: preparing repositories, collecting data and references,
working through the repositories, and the branch → audit → gate → PR →
merge → tag → record loop.

What it does not hold, and where that lives instead:

| content | authority |
|---|---|
| **design** (what each WP builds) | `CONCEPT.md` |
| **status and decisions** of a repository | that repository's HANDOVER |
| **work queue** | GitHub issues |

This guide cites work packages by ID and never restates them.

Who does what:

| role | does |
|---|---|
| **You** | decides, reviews, **merges**, supplies data and documents, runs MATLAB when no MCP bridge answers |
| **Session** | a Claude Code (or chat) session working in **one** repository: implements, audits, pushes, opens draft PRs, writes the record; **never merges** |

---

## 1. The standard loop — identical in every repository

Every WP runs through these thirteen steps. Nothing is skipped; where a step
does not apply, the PR body says why.

| # | step | who | what exactly |
|---|---|---|---|
| 1 | Start | Session | `git fetch && git checkout main && git pull --ff-only`. Read the repository's HANDOVER, the WP row in `CONCEPT.md` 10.1, and the WP's issue. Declare the **tier** in the first line: A = MATLAB reachable locally (MCP bridge); B = no local MATLAB, the MATLAB suite runs in CI on the self-hosted runner. **Both run MATLAB; either works for any WP.** B's feedback loop is slower (one CI run per push), and B cannot run anything CI does not run. |
| 2 | Branch | Session | `git checkout -b claude/<wp-id>-<slug>` (for example `claude/g-01-multi-column`). Your own branches: `mw/<wp-id>-<slug>`. Always from a current `main`. |
| 3 | Freeze the scope | Session | First commit on the branch: `record: freeze scope <WP-ID>` in the HANDOVER, stating what will be true afterwards and what is out of scope. |
| 4 | Implement | Session | Code, help block (template: `CONCEPT.md` 9.1), tests in all seven categories, regenerated documentation — **in the same change**. Commit messages: `<type>: <summary>`, with type ∈ `feat` `fix` `docs` `test` `record` `chore` `ci` `security`. |
| 5 | Static audit | Session | The repository's audit command (section 2). It must exit 0 before any push. |
| 6 | Predict | Session | Test count per class as **passed + failed + incomplete = total**, written into the PR body **before** any run. |
| 7 | Push, then a draft PR at once | Session | `git push origin HEAD:refs/heads/<branch>`, check with `git ls-remote`. Open a **draft** PR immediately, title `<WP-ID>: <summary>`, body from section 5, containing `Closes #<issue>`. A branch without a PR gets **no CI run**. |
| 8 | CI | automatic | Every required check of the repository (section 2) must be green on the **last** commit. |
| 9 | Local gate | You or Session (tier A) | The repository's MATLAB gate command (section 2). The verdict goes into the PR body with the date and the MATLAB release. |
| 10 | Record | Session | HANDOVER rows in **the same PR**: measured status, the verdict per tier, any debt with its reason, and the "next session" note. **No record, no merge.** |
| 11 | Ready | Session, then you | The Session posts both verdicts (CI run id, local gate) as a PR comment; **you** click *Ready for review*. The token cannot do it: `markPullRequestReadyForReview` returns FORBIDDEN for it (measured 2026-09-18). |
| 12 | Merge | **You only** | Checklist in section 6. Method: **Create a merge commit**. Then delete the branch. |
| 13 | Release | You + Session | Only when the WP completes a release (section 3): version bump in the PR before the merge; after the merge an annotated tag and a GitHub release; open the PRs that raise downstream minimum versions. |

**Standing rules**
- **One open PR per repository.** A batch is one PR with one commit per WP
  row.
- **Workflow changes stand alone.** Anything under `.github/`, a gate script
  or an audit script is its own PR, and you read it before merging.
- **A tier that is unavailable is a recorded debt, not a skip.** A merge on
  the other tier's green is allowed only if the record row names the debt and
  its reason. The later run that clears it says so.
- **Every new check is fault-injected in the same PR:** it must fire on a
  broken input and stay silent on a healthy one.
- **Token:** read from the project file at call time, never echoed, never in
  a remote URL, output piped through `sed "s/$TOKEN/***/g"`.
- **Tags are never moved or deleted.** The rulesets forbid it anyway.
- **Never push to the branch of a merged PR.** The push silently recreates
  the branch without a PR, and no CI runs, although `git push` and
  `git ls-remote` both look like success (NonGravForces, twice on
  2026-09-18). Follow-up work starts on a new branch from `main`.

---

## 2. Per-repository parameters (measured 2026-09-18)

All seven repositories are **private**. Each has a ruleset `Main Protection`
(no deletion, no force push, required status checks) and a tag ruleset
(`~ALL`: no deletion, no force push). The MATLAB suites run on the
**self-hosted Windows runner**.

**Where the record and the version live**

| repository | record file | version source |
|---|---|---|
| gracefoReading | `HANDOVER.md` (A status, E obligations, F decisions) | `Contents.m`, `version.m`, `docsrc/functionSpecs.json` (three literals, O-3) |
| referenceSystem | `HANDOVER_referenceSystem.md` (revision rows) | `Contents.m` |
| NonGravForces | `HANDOVER.md` (Part H obligations, Part I decisions); `CLAUDE.md` names the obligation range | `Contents.m` / `toolboxVersion` |
| lsqvce | `dev/HANDOVER.md` | `Contents.m` |
| ci-actions | `README.md`, `VERSIONING.md` | tags |
| timeSeriesPreparation (new) | `HANDOVER.md`; `docs/CONCEPT.md`, `docs/GUIDE.md` | `Contents.m` |
| rangingPreparation (new) | `HANDOVER.md` | `Contents.m` |

**How to check a change** (static audit runs without MATLAB; the gate needs
MATLAB)

| repository | static audit | MATLAB gate | required CI checks |
|---|---|---|---|
| gracefoReading | `python3 docsrc/sourceIntegrity.py && python3 docsrc/auditHelp.py && python3 docsrc/generate_docs.py && git diff --exit-code -- html/` (then `git checkout -- doc/gracefoReading_Guide.pdf` if only its timestamp moved) | `setupGraceFOReading; addpath('ci'); runCI('Exit', true)` | `MATLAB suite`, `Help audit and docs in sync` |
| referenceSystem | `python3 auditPackage.py` and `sh test/c/runStandaloneTests.sh` | `matlab -batch referenceSystemCiGate` | `audit`, `csuites`, `matlab` |
| NonGravForces | `python3 auditPackage.py` | `matlab -batch ciGate` | `matlab`, `audit` |
| lsqvce | `python3 dev/docs_src/audit_tree.py && python3 dev/docs_src/audit_selftest.py` | `matlab -batch "cd('dev/tests'); ci_gate"` | `audit`, `matlab` |
| ci-actions | — | — | none; a PR is required |
| timeSeriesPreparation | shared audit (C-01) and generator (C-03), from a ci-actions `v1.3.2` checkout: `python3 <ci-actions>/matlab-audit/audit.py --config .github/matlab-audit.json && python3 <ci-actions>/matlab-docs/generate.py --config .github/matlab-docs.json` | `matlab -batch "runTest_timeSeriesPreparation('fast', Coverage = true, SearchDatabase = true, Exit = true)"` (3.0.0) | `local / MATLAB local` |
| rangingPreparation | shared audit (C-01) | `matlab -batch rangingPreparationCiGate` (L-00) | `audit`, `matlab` (set after the first CI run) |

**What CI needs besides the code**

| repository | data pool | sibling checkouts |
|---|---|---|
| gracefoReading | `DATAPOOL` (organisation variable, passed by ci-actions v1.6.0; the only name read since gracefoReading 2.1.0) | — |
| referenceSystem | `DATAPOOL` (organisation variable, passed by ci-actions v1.6.0); its fast tier uses an empty folder | — |
| NonGravForces | `DATAPOOL` (organisation variable, passed by ci-actions v1.6.0); nothing is fetched | `REFERENCE_READ_TOKEN`: referenceSystem, gracefoReading, odeSuite, timeSeriesPreparation, lsqvce |
| lsqvce | — | — |
| ci-actions | — | — |
| timeSeriesPreparation | `DATAPOOL` (organisation variable, passed by ci-actions v1.6.0), kept for tier realdata or all only, emptied for unit and speed (2026-11-30) | `REFERENCE_READ_TOKEN`: gracefoReading; lsqvce (tests only) |
| rangingPreparation (not yet created) | `DATAPOOL` | `REFERENCE_READ_TOKEN`: referenceSystem, gracefoReading, timeSeriesPreparation, lsqvce |

---

## 3. Versioning, tagging, releases — the same everywhere

This follows `ci-actions/VERSIONING.md`, which remains the authority.

- **Semantic versioning, `MAJOR.MINOR.PATCH`.** `Contents.m` holds the
  single source.
  - PATCH = fixes; it is **not** a revision counter.
  - MINOR = new capability that leaves callers working.
  - MAJOR = a caller breaks.
  - New repositories start at `0.y.z`.
- **Version bump:** its own commit (`chore: version X -> Y`) in the release
  PR, touching every literal the repository has. `Updated:` stamps move only
  where content changed.
- **Tag after the merge, on the merge commit of `main`:** annotated, lowercase
  `v`, never moved.
  ```bash
  git fetch origin && git checkout main && git pull --ff-only
  git tag -a vX.Y.Z -m "<repo> vX.Y.Z - <one line from the CHANGELOG>" <merge-sha>
  git push origin vX.Y.Z
  git ls-remote --tags origin vX.Y.Z          # read it back
  ```
- **GitHub release** for the tag, with the CHANGELOG section as notes (web UI
  or `gh release create vX.Y.Z --notes-file <file>`).
- **Where a repository has a release workflow** (`ci-actions/matlab-release`,
  `mode: file`; timeSeriesPreparation since 2026-09-23), the merge does the
  two steps above: an annotated tag on the merge commit, read back, then the
  release. The hand steps remain the fallback when that job fails.
- **Dependency minimums** (`MAJOR.MINOR`) move in the same PR as the
  dependency's version change that requires them.

**Measured anomalies — record them, do not "fix" them (tags are
immutable)**

| repository | anomaly | action at its next release |
|---|---|---|
| referenceSystem | `Contents.m` 2.1.244, while tags `v2.2.0` and **`V2.2.1`** (capital V) exist; all tags lightweight; the revision counter kept counting after VERSIONING.md | issue referenceSystem#27: release **2.3.0** (proposal), annotated |
| lsqvce | `Contents.m` 6.1, newest tag `v5.2.1` | **resolved 2026-09-19:** `Contents.m` 6.1.0, annotated tag `v6.1.0` on `21e470d`, release published (lsqvce#108, #107 closed) |
| NonGravForces | stray tag `v.0.10.0`; five lightweight tags | recorded in O-26; next tags annotated |
| gracefoReading | `v1.0.0` and `v1.0.2` lightweight (`v1.0.1` annotated) | O-4; next tags annotated |
| timeSeriesPreparation | `v0.1.0` lightweight, on `7fe24f3` (the X-02 merge) instead of the X-04 merge `f969ecb`; created in the release UI with generated notes | CHANGELOG 0.1.0 lists X-06 and X-02; next release 0.2.0 annotated, by the release workflow |
| ci-actions | README says gracefoReading has no required contexts; the ruleset requires two | handled in C-01 (ci-actions#2) |

---

## 4. Stage A — prepare (once, before any code)

**A1 — Token access to the new repositories.** The current token stays
(owner decision, 2026-09-18). Two checks once A3 and A4 are done:
1. **Checkpoint:** a Session reads the metadata of both new repositories with
   the token. If it was issued for selected repositories only, add the two new
   ones to it.
2. **Checkpoint at X-00b**, the first push of a file under `.github/workflows/`:
   if the push is refused, the token lacks the permission "Workflows: Read and
   write".

**A2 — Organisation settings.**
- **Variable `DATAPOOL`** at organisation level (named `READING_DATA_POOL`
  until 2026-11-30), visible to the repositories whose CI reads the pool
  (gracefoReading, referenceSystem, NonGravForces, timeSeriesPreparation;
  rangingPreparation once it exists). Its value is
  the **DATAPOOL root** on the runner machine (owner decision 2026-09-19;
  section 5). It is the single authority: no repository-level pool
  variable remains (checked 2026-11-30).
- **Secret `REFERENCE_READ_TOKEN`** at organisation level: a separate
  fine-grained token with Contents: Read on gracefoReading, referenceSystem,
  lsqvce, odeSuite and timeSeriesPreparation. It must be visible to
  NonGravForces, timeSeriesPreparation and rangingPreparation.
- **Self-hosted runner:** an organisation runner group that includes the two
  new repositories. The alternative is to register the runner per repository.
- **Checkpoint:** in each new repository, Settings → Actions shows the runner
  and the variable.

**A3 — Create `timeSeriesPreparation`.**
1. New repository, **private**, containing only a README; licence as for the
   other toolboxes (MIT, as gracefoReading and NonGravForces).
2. Settings → General:
   - "Allow merge commits" on;
   - **"Automatically delete head branches" on**.
3. Settings → Rules → New ruleset **Main Protection**:
   - target `main`;
   - restrict deletions; block force pushes;
   - require status checks: add `audit` and `matlab` **after** the first CI
     run has created them.
4. New tag ruleset **Tag protection**, target `~ALL`: restrict deletions,
   block force pushes.
5. **X-00a (Session, in the new repository):**
   - move `docs/timeSeriesPreparation/` from gracefoReading's branch
     `claude/preproc-concept` to `docs/`: `CONCEPT.md`, `GUIDE.md`, `inputs/`;
   - add a `HANDOVER.md` stub (status: no code) and the README;
   - open the X-00a PR as a draft (it closes issue #1). There is no CI yet:
     you review and merge by hand, the only merge without CI.
6. **Then gracefoReading #15:**
   - the Session removes `docs/timeSeriesPreparation/`;
   - O-13 points to the new repository;
   - the G-01…G-06 records stay;
   - static audit, CI green, record, ready → you merge. **Done 2026-09-18**
     with a merge commit (`de87fbf`); the planned squash did not happen, so
     the drafts and input zips are in gracefoReading's history (accepted;
     HANDOVER F).
7. **Then NonGravForces #57:** the Session updates the concept path in O-45;
   audit, CI green → **you merge**.

**A4 — Create `rangingPreparation`.** Same settings as A3, steps 1–4. Its
content arrives with L-00, after C-01.

**A5 — Issues.**
- Existing repositories: the issues were opened on 2026-09-18 (appendix A).
- New repositories: the Session opens one issue per WP right after creation,
  using the rows of `CONCEPT.md` 10.1 (X-…, L-…).

**A6 — Labels (optional):** `wp`, `record`, `release`, `debt`, `workflow`, in
every repository.

---

## 5. Stage B — collect the data

**Pool layout — the data pool convention of 2026-11-28, revised
2026-12-01 (files as downloaded).** Where the pool
is and how its folders are named is `docs/DATA_POOL.md` (sections 1-5, the
same text in every toolbox; section 6, this toolbox's products and test
data). The root is resolved by `timeSeriesPreparation.internal.dataPool`:
the `DataPool` argument, else `DATAPOOL`; the preference `astrobayer/dataPool`
is neither read nor written (3.0.0). `runTest_timeSeriesPreparation("deep",
DataPool = <absolute folder>)` hands the folder to the tests as `DATAPOOL`;
the fast tier unsets it for its run. The shared CI workflow passes the
organisation variable `DATAPOOL`; `ci.yml` gives it to the deep tier as
`DataPool` and refuses a deep run without it. Test fixtures live **below the root**, in their product
folders (owner decisions 2026-09-19 and 2026-11-28).

**Which files the tests need, and from where (2.0.0).** Nothing downloads:
no setup, function, test or workflow fetches data (plan
PLAN_USER_DATA_LEAN_CI, 2026-11-29). Two tiers since 3.0.0, chosen with
`runTest_timeSeriesPreparation(tier)`; the deep tier is everything below:

- **fast** (`"fast"`, every pull request, 5 min or less of job time on A8):
  committed data only. The tests that need real files read the excerpts of
  `tests/data/excerpts/` (17 files, 3.8 MB; one folder per day below it, the
pool's layout before 2026-12-01, kept for the committed record), cut
  from the full days by `tests/data/make_excerpts.m`, which keeps the
  upstream name and format and sets only the record count and time span of
  the header. Their provenance is `tests/data/SOURCES.json` (schema 2: file,
  source SHA-256, cut, records, excerpt SHA-256, size, the tests that read it,
  licence) and the table of `tests/data/excerpts/README.md`;
  `tests/TestDataSources.m` checks the files, the limits (1 MB per file, 5 MB
  in all), that every excerpt is read by its tests and that the README is the
  record. A new excerpt is a new row of `make_excerpts.m`'s CUTS, then
  `make_excerpts()` and the record in the same change;
  `make_excerpts(Check = true)` re-cuts from the pool and compares.
- **realdata** (in `"deep"`, dispatch, tag `realdata`): the full days in the
  pool (`docs/DATA_POOL.md` section 6 lists them), read from the daily
  archives as downloaded through `tests/poolDayFile.m`, which calls
  `gracefoReading.poolFiles` (gracefoReading 2.2.0; it extracts into
  `<pool>/cache/gracefoReading/` and reuses that); each test is incomplete
  when its day's archive is absent and fails when the archive cannot be
  opened. `TestDefectCatalogueRealData`,
  `TestTemplatesRealData` and `TestIntegrationRealData` are the unchanged
  full-day twins of the fast excerpt tests, with the whole-day counts.
- **speed** (in `"deep"`, dispatch, tags `speed` and `extended`): benchmarks,
  one-time verifications and slow studies.

`setup_timeSeriesPreparation` prints the catalogue of the products the
realdata tests read (`timeSeriesPreparation.internal.dataCatalogue`): for
each the owner whose `DATA_POOL.md` section 6 says where to download it,
the files as downloaded and the folder it goes to; given `DataPool`, it
marks each `[ok]` or `[missing]` in that folder.

```
<ROOT>\RawData\tests\realdata\                   flat day fixtures (2020-01-01, 2025-01-01, all products)
<ROOT>\GRACEFO\L1B\RL04\<yyyy>\                   daily archives gracefo_1B_<date>_RL04.ascii.{noLRI,LRI,ACX}.tgz,
                                                  SHA256SUMS_<yyyy-mm>.txt, SOURCE_<yyyy-mm>.txt
<ROOT>\ITSG\operational\GRACEFO-1|2\<product>\<yyyy>\  ITSG operational products (TU Graz layout; <ROOT>\GRACEFO-1|2\ until 1.7.0, read for one release)
<ROOT>\ITSG\                                      ITSG README files, SHA256SUMS_<yyyy-mm>.txt, SOURCE_<yyyy-mm>.txt
<ROOT>\GRACEFO\DOCUMENTS\TECHNICAL_NOTES\<date>\    TN-01 SOE, TN-01a SCE, TN-01b (one folder per server version)
<ROOT>\GRACEFO\LRI1B\AEI_v54\<yyyy>\               AEI LRI1B v54, <yyyy>-month<mm>_RL54_Level1B.tgz as downloaded (v52 removed 2026-12-01)
<ROOT>\GRACE\L1B\JPL\RL02\<yyyy>\                    classic daily archives grace_1B_<date>_02.tar.gz, as downloaded (binary records)
<ROOT>\GRACE\L1B\JPL\RL03\<yyyy>\<yyyy-mm-dd>\         classic RL03 (KBR1B, SCA1B only); ACT1B_transplant_2016-11-13_2017-06-29\
<ROOT>\ZARM\ACC|AccTransplant|ModRadAcc\<yyyy>\          ZARM calibration (all), transplant and modelled radiation (reference months)
<ROOT>\AOD\, GravityField\, Tides\, Ephemeris\, …    existing, not part of this plan
```

gracefoReading's tests still read the fixture folder through its
repository-level variable; G-07 (gracefoReading#23) moves them to
`<ROOT>\RawData\tests\realdata` so the repository variable can go. Space
weather and CERES (D-5) are not in the DATAPOOL: NonGravForces fetches them
into its own `data\` folder.

**Daily L1B archives (measured on the ISDC mirror).** Each day has three:
- `noLRI`: ACT1B (C, D), AHK1B, CLK1B, GNI1B, GNV1B, GPS1B, IHK1B, IMU1B,
  KBR1B, MAG1B, MAS1B, SCA1B, THR1B, TIM1B, TNK1B, USO1B;
- `LRI`: LRI1B, LHK1B, LLK1B, LSM1B;
- `ACX`: AC01B, ACH1B, ACM1B, ACS1B, ACU1B (D only).

**ACC1B is not distributed in RL04.** Each archive carries an MD5 list, which
is verified on extraction.

**Data plan**

| id | what | days | source | used by |
|---|---|---|---|---|
| D-1 | L1B RL04, all products of the three daily archives (no ACC1B in RL04); housekeeping AHK1B / LHK1B are the V-13 / V-14 candidates | 2020-01-01 | PO.DAAC collection `GRACEFO_L1B_ASCII_GRAV_JPL_RL04` (DOI 10.5067/GFL1B-ASJ04, CMR `C2036882118-POCLOUD`; daily granules `gracefo_1B_<date>_RL04.ascii.LRI` / `.noLRI`), mirror `https://isdc-data.gfz.de/grace-fo/Level-1B/JPL/INSTRUMENT/RL04/` | G-04, ORC-3, X-10 |
| D-2 | the same products | 2020-01 (31 days) | as D-1 | N-10, ORC-10, ORC-12, V-12 |
| D-3 | ITSG operational products: kinematicOrbit, reducedDynamicOrbit, attitude, nonConservativeForces, and the server README files | 2020-01 | `https://ftp.tugraz.at/pub/ITSG/satelliteOrbitProducts/operational/` | V-4, ORC-4, N-12 |
| D-4 | official event lists TN-01 SOE, TN-01a SCE, TN-01b KBR/GPS statistics (living documents) | whole mission | `https://isdc-data.gfz.de/grace-fo/DOCUMENTS/TECHNICAL_NOTES/` (owner) | G-05, X-05 |
| D-5 | space weather, CERES | as NonGravForces fetches them | `setupNonGravForces('FetchData', …)` (existing mechanism) | N-02, N-11 |
| D-6 | alternative LRI1B: AEI LRI1B v54, the only AEI release since 2026-12-01 (v52, with RTC1B, was collected first and is removed) | 2020 Q1 | AEI, `GRACEFO/LRI1B/AEI_v54/<yyyy>/<yyyy>-month<mm>_RL54_Level1B.tgz` (owner; documented in gracefoReading's `docs/DATA_POOL.md` section 6) | ORC-13, L-09 |
| D-7 | alternative attitude: ITSG attitude (owner) — comes with D-3 | 2020-01 | `https://ftp.tugraz.at/pub/ITSG/satelliteOrbitProducts/operational/GRACEFO-1/attitude/` (and GRACEFO-2) | N-12, L-07 |
| D-8 | **classic GRACE A/B**, three months: 2008-07 (before April 2011), 2012-01 (thermal control off), 2017-01 (GRACE-A→B transplant), plus the transplant archive | 3 months | `https://isdc-data.gfz.de/grace/Level-1B/JPL/INSTRUMENT/RL02/` (full set) and `…/RL03/` (KBR1B, SCA1B, transplant) (owner) | G-02, X-13, N-08, L-06 |
| D-9 | defect catalogue: one real day per defect class (V-12) | from D-2 | chosen by a Session and recorded in timeSeriesPreparation's HANDOVER (file, epoch range, expected verdict) | X-05, X-17, L-02, N-02 |
| D-10 | external ACC calibration series (V-11): ZARM POD-based calibration, GRACE-C 2018–2023 and GRACE A/B 2002–2016 (convention ACC_cal = s·(ACC + b)); for the reference months also ZARM's GRACE-D transplant and modelled radiation accelerations | whole missions / reference months | `https://www.zarm.uni-bremen.de/zarm_daten/` (Wöske et al. 2024; owner-approved) | ORC-10, ORC-12, N-02 |

**Procedure — runner tools** (branches kept in timeSeriesPreparation, run by
reopening their throwaway PR; never merged):
- `claude/inventory-runner-data` (PR #24): `tools/inventoryRunnerData.ps1`.
  A read-only listing and classification of the DATAPOOL and the runner's
  work folders.
- `claude/fetch-2020-01` (PR #25): `tools/fetchPoolData.ps1 -Month <yyyy-mm>`.
  - Fetches D-2 from the ISDC mirror (anonymous) and D-3 from TU Graz
    (anonymous).
  - Verifies the source MD5 of every extracted L1B file.
  - Never overwrites or deletes; a differing file is reported as CONFLICT and
    kept.
  - Writes `SHA256SUMS_<yyyy-mm>.txt` and `SOURCE_<yyyy-mm>.txt` next to the
    data.
  - Idempotent: a re-run fills gaps only.
  - For another month, change `-Month` in `.github/workflows/fetch.yml` on a
    new branch.
- `claude/fetch-d4-d6` (PR #27): `tools/fetchDocsAlt.ps1`. Fetches D-4
  (each technical-note version in a folder named after the server date) and
  D-6 (sizes checked against the catalogue); same no-overwrite rules.
- `claude/fetch-d8` (PR #29): `tools/fetchClassic.ps1 -Months '…' -RL02Months '…' -Transplant`.
  Classic RL03 monthly archives, RL02 daily archives, and the transplant
  archive. **Quote the month list**: unquoted, PowerShell binds it as an
  array (the first run failed on that).
- `claude/fetch-d10-zarm` (PR #30): `tools/fetchZarm.ps1 -Months '…'`. Every
  ZARM ACC calibration file; AccTransplant and ModRadAcc for the listed months
  only.

Rules:
- **Never commit pool data** to any repository. The small trimmed fixtures
  under a repository's `tests/realdata/` are the only exception.
- **Checkpoint:** G-06 verifies the pool against the manifests. Until then,
  the fetch tool's MD5 check and the SHA-256 manifests are the record.

---

## 6. Stage C — collect the references

The single bibliography is the register `docs/dev/references/REFERENCES.md` in
timeSeriesPreparation (created 2026-09-19).
- Each row: id, full citation, where the local copy lives, what it is needed
  for.
- **Local copies live in the DATAPOOL** (`GRACEFO\DOCUMENTS\…`,
  `GRACE\DOCUMENTS\…`, with the ISDC folder names), not in the repository.
  This is one pattern for everything downloaded, and it keeps binaries out of
  git.
- Papers are registered by DOI; a copy is added only when a WP needs its
  equations and the paper is open access.
- Fetch tool: branch `claude/fetch-docs` (PR #31), `tools/fetchReferenceDocs.ps1`.
  It mirrors the Level-1-relevant ISDC documentation for both missions (AOD1B
  descriptions and Level-2 documents skipped).
- **A V-item closes only when its number is read from the registered
  document**, with page or table cited in the HANDOVER row. The research
  answers in `CONCEPT.md` 9.2 are expected values, not facts.

**Documents**

| id | document | needed for | source |
|---|---|---|---|
| R-1 | Wu, Kruizinga, Bertiger: *GRACE Level-1B ATBD*, JPL D-27672 | V-1, V-2, ORC-1 | PO.DAAC / ISDC documents |
| R-2 | Wen et al.: *GRACE-FO Level-1 Data Product User Handbook*, JPL D-56935 (2019) | V-1, V-2, V-3, V-13 | `https://isdc-data.gfz.de/grace-fo/DOCUMENTS/Level-1/` |
| R-3 | McCullough et al.: *Calibrated GRACE-FO accelerometer data products (ACT)*, JPL D-103863 (2019) | V-5 | PO.DAAC GRACE-FO documentation |
| R-4 | Case, Kruizinga, Wu: *GRACE Level-1B Data Product User Handbook*, JPL D-22027 (2010) | V-8, G-02 | PO.DAAC GRACE documentation |
| R-5 | Bettadpur (2012): GRACE product specification with the macro model | V-9, N-07 | **you supply** (CSR / PO.DAAC) |
| R-6 | TN-01 / TN-01a event lists and their description | G-05, V-15 | ISDC / PO.DAAC |
| R-7 | ACX / ACX2 and RL06.3 release notes, GRACE-FO SDS newsletters | V-16 | PO.DAAC / GRACE Tellus |
| R-8 | SYSU LRI1B documentation (Table 1), AEI and HUST product descriptions | V-2, ORC-13 | provider pages |
| R-9 | ITSG server `README.txt`, `README_referenceFrames.txt` | V-4 | TU Graz FTP |

**Papers (DOI; local copy only if open access):**
- Bandikova et al. 2019, Adv. Space Res.
- Behzadpour et al. 2021, JGR Solid Earth
- Harvey et al. 2022, Adv. Space Res.
- Harvey & Sakumura 2019
- Klinger & Mayer-Gürr 2016, Adv. Space Res.
- Kvas et al. 2019, JGR Solid Earth
- Peterseim et al. 2012, Adv. Space Res.
- Pan & Xiao 2024, Sensors
- Yan et al. 2021, J. Geod.
- Müller et al. 2022, Remote Sensing
- Müller/Yan et al. 2025, J. Geod.
- Misfeldt et al. 2023, Remote Sensing
- Wegener et al. 2020, J. Spacecraft Rockets
- Abich et al. 2019, PRL
- Ren et al. 2022, Remote Sensing
- Hu et al. 2022, Remote Sensing
- Li et al. 2025, Remote Sensing
- Siemes et al. 2023, J. Space Weather Space Clim.
- Vielberg et al. 2020, J. Geod.
- Tapley et al. 2015

The full citations are in the research report of 2026-09-18; the register
copies them once.

---

## 7. Stage D — the order of work

**Principles**
1. Build from the bottom of the dependency graph upward.
2. Settle facts that could change a design (V-items) before building on them.
3. Ship small releases early, so downstream repositories can work in
   parallel.
4. Keep one open PR per repository.
5. Shared infrastructure comes before the repositories that use it.

Release numbers below are proposals. Each release PR decides from its
CHANGELOG: MINOR for new capability, PATCH for fixes.

### Phase 0 — prerequisites (no toolbox code)

| step | what | done when |
|---|---|---|
| 0.1 | Stage A (A1–A6) | token reaches both new repositories; both exist with rulesets; X-00a merged; #15 and #57 merged |
| 0.2 | Stage B, D-1 to D-7 (D-8 when you supply it, D-9 after D-2) | `MANIFEST.sha256` written; `sha256sum -c` passes |
| 0.3 | Stage C; close the V-items that documents answer: V-1, V-2, V-3, V-5, V-8, V-13 to V-16 | **done 2026-09-19** (CONCEPT 9.3); open: V-2 LRI numbers, V-6, V-7, V-10, V-12 |
| 0.4 | lsqvce#107: V-6 read from source, then release **lsqvce v6.1.0** (annotated) | **done 2026-09-19**: V-6 closed (CONCEPT 9.3); `v6.1.0` tagged on `21e470d` and released |

### Phase 1 — foundations, four repositories in parallel

| repository | sequence | release after |
|---|---|---|
| ci-actions | C-01 → C-03 → C-02 | tags `v1.1.0` (C-01), `v1.2.0` (C-03), `v1.3.0` (C-02) |
| gracefoReading | G-01 → G-03 → G-04 → G-05 → G-06 | `v1.0.3` after G-01; `v1.1.0` after G-06 |
| referenceSystem | R-01 (#25) → R-02 (#26), with #27 | `v2.3.0` |
| timeSeriesPreparation | X-00b (needs C-01; merged PR #36) → X-01 (batched with X-03, owner 2026-09-22) | — |

### Phase 2 — timeSeriesPreparation, the critical path

X-03 → X-04 (**v0.1.0**) → X-05 (**v0.2.0**) → X-06 → X-02 → X-07 → X-08 →
X-09 → X-10 (**v1.0.0**) → X-14 → X-16 → X-15 (**v1.1.0**) → X-17 → X-18
(**v1.2.0**)

Downstream starts as soon as a release exists:

| release | NonGravForces | rangingPreparation |
|---|---|---|
| v0.1.0 | N-04 | L-00 (after C-01) → L-01 → L-04 |
| v0.2.0 | N-01 | L-02 |

### Phase 3 — applications

| repository | sequence | release after |
|---|---|---|
| NonGravForces | N-02 (with N-06; needs timeSeriesPreparation v1.0.0, R-02, lsqvce v6.1.0, **lsqvce#110** closed) → N-03 → N-11 → N-12 → N-09 (needs timeSeriesPreparation v1.1.0) → N-10 → N-05 | `v0.13.0` after N-02/N-06; `v0.14.0` after N-05 |
| rangingPreparation | L-03 → L-05 → L-08 → L-07 (needs N-12) → L-09 | `v0.1.0` after L-05; `v0.2.0` after L-09 |

### Classic GRACE track — starts when D-8 arrives, in parallel

G-02 (gracefoReading `v1.2.0`) → X-13 → N-07 (needs R-5) → N-08, and X-13 →
L-06.

### Phase 4 — closing

X-11 (reports), C-04 (the executed processing-chain page), X-12 (when the
handbook is available).

**Critical path to the first calibration:** C-01 → X-00b → X-01 → X-03 →
X-04 → X-05 → X-06 → X-02 → X-07 → X-08 → X-09 → X-10 → N-02.

---

## 8. Checklists and templates

**PR body (every PR)**

```
Closes #<issue>.  WP <ID> — CONCEPT.md 10.1 row <ID>.
Tier: A | B — <what the tier does not give>.
Scope (frozen in HANDOVER <row>): <one paragraph>.
Prediction: <passed> + <failed> + <incomplete> = <total>   (per class: …)
Static audit: <command> → <exit code / findings>.
CI: run <id> → <each required check>.
Local gate: <command>, <MATLAB release>, <date> → <verdict>.
Record: HANDOVER <rows>.   Debt: none | <named, with reason>.
Release: none | vX.Y.Z (bump commit <sha>).
```

**Merge checklist (you)**
1. Every required check is green on the **last** commit.
2. The local gate verdict is cited, or the missing tier is named as a debt.
3. The prediction matches the measured run: all three numbers.
4. The record rows are in the diff, and the HANDOVER status line quotes
   measured numbers.
5. Any `.github/` or gate change has been read line by line.
6. **Create a merge commit** → delete the branch → check that the issue
   closed.
7. If a release: section 3 (tag, read back, GitHub release), then open the
   downstream minimum-version PRs.

**Release checklist (Session, inside the release PR)**
1. `chore: version X -> Y` touches every version literal; CHANGELOG section
   written.
2. Documentation regenerated; the static audit is clean after the bump.
3. Record row: version, verdicts, what the release contains (WP IDs).

**Session preamble (paste at the start of every Claude Code session)**

```
Repository <name>, WP <ID>, issue #<n>. Read the HANDOVER, CONCEPT.md 10.1 row <ID>
and GUIDE.md sections 1-3 before any code. First line of your reply: the tier.
Follow the standard loop (GUIDE 1) with this repository's commands (GUIDE 2).
Freeze the scope in the HANDOVER first; predict the test count; open a draft PR
at once; never merge; never move a tag; token rules as in GUIDE 1.
Close with: record entry, verdict per tier with debts, next-session note,
next action as a command.
```

---

## Appendix A — issue map (opened 2026-09-18)

| repository | WP → issue |
|---|---|
| gracefoReading | G-01 #16 · G-02 #17 · G-03 #18 · G-04 #19 · G-05 #20 · G-06 #21 |
| referenceSystem | R-01 #25 · R-02 #26 · versioning #27 |
| NonGravForces | N-01 #58 · N-02 #59 · N-03 #60 · N-04 #61 · N-05 #62 · N-06 #63 · N-07 #64 · N-08 #65 · N-09 #66 · N-10 #67 · N-11 #68 · N-12 #69 |
| lsqvce | release v6.1.0 + V-6 #107 |
| ci-actions | C-01 #2 · C-02 #3 · C-03 #4 · C-04 #5 |
| timeSeriesPreparation | X-00a #1 (PR #2, merged) · X-00b #3 · X-01 #4 · X-02 #5 · X-03 #6 · X-04 #7 · X-05 #8 · X-06 #9 · X-07 #10 · X-08 #11 · X-09 #12 · X-10 #13 · X-11 #14 · X-12 #15 · X-13 #16 · X-14 #17 · X-15 #18 · X-16 #19 · X-17 #20 · X-18 #21 |
| rangingPreparation | L-00 #1 · L-01 #2 · L-02 #3 · L-03 #4 · L-04 #5 · L-05 #6 · L-06 #7 · L-07 #8 · L-08 #9 · L-09 #10 |
