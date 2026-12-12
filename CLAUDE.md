# CLAUDE.md — timeSeriesPreparation

**`HANDOVER.md` is the single point of truth** (status, obligations, repository
decisions); `docs/CONCEPT.md` holds the design and its decisions, `docs/GUIDE.md` the
order of work and every procedure. This file points, it does not restate.

## Commands

```matlab
setup_timeSeriesPreparation(Save = false)                            % THE setup, this session
runTest_timeSeriesPreparation()                                      % THE test entry point: fast
runTest_timeSeriesPreparation("deep", DataPool = "E:\DATAPOOL")      % every test, the full data
```

```bash
python3 deps/ci-actions/matlab-audit/audit.py --config .github/matlab-audit.json --root .
python3 deps/ci-actions/matlab-docs/generate.py --config .github/matlab-docs.json --root . --write
python3 tools/checkTierRepresentatives.py --selftest && python3 tools/checkTierRepresentatives.py
```

`deps/` holds the checkouts CI makes (ci-actions, gracefoReading, lsqvce); git ignores it.
A version bump changes `+timeSeriesPreparation/Contents.m` and every footer
(`timeSeriesPreparation vX.Y.Z |`); then regenerate the docs and the catalogue
(`audit.py --write-catalogue`).

## Layout

The common layout of every astrobayer toolbox (ci-admin `docs/REPO_LAYOUT.md`):

```
+timeSeriesPreparation/   the code
setup_timeSeriesPreparation.m   runTest_timeSeriesPreparation.m   info.xml
README.md  CHANGELOG.md  HANDOVER.md  CLAUDE.md  LICENSE  THIRD_PARTY_NOTICES.md
docs/       CONCEPT.md, GUIDE.md, DATA_POOL.md, errorIdentifiers.md; dev/ (inputs, references)
html/       generated reference pages
tests/      test classes; data/, oracles/ (pyxcheck/), qc/, sigtools/
examples/   sigtools demos
tools/      checkTierRepresentatives.py
```

## Rules

- Every function takes absolute paths (a reader also a bare file name on the MATLAB path);
  nothing looks a data folder up.
- Predict the test count; never widen a tolerance to pass. Matthias alone merges.
