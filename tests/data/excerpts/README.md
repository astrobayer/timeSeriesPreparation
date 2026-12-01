# Test excerpts

Small cuts of real GRACE-FO and GRACE Level-1B files, read by the fast tests
(every pull request). Nothing here is downloaded by a test or a setup
(timeSeriesPreparation 2.0.0): the tests read only these committed files, and
the full days in the user's data pool are read only by the `realdata` tests,
which run when started by hand.

- **Made by** `tests/data/make_excerpts.m`, the one authority on each cut. It
  keeps the upstream file name and format; only the header fields that state
  the record count and time span are set to the cut. `make_excerpts(Check = true)`
  re-cuts them from the pool and compares them byte for byte.
- **Provenance record**: `tests/data/SOURCES.json` (schema 2), the same rows as
  the table below, with each excerpt's own SHA-256. `tests/TestDataSources.m`
  checks the files against it, the limits of 1 MB per file and 5 MB in all,
  and that every excerpt is read by a test.
- **Folders**: one per day (`excerpts/GRACEFO/L1B/RL04/<yyyy>/<yyyy-mm-dd>/<file>`),
  the pool's layout before 2026-12-01, kept as the committed record. The pool
  itself holds the days as the archives were downloaded (`docs/DATA_POOL.md`
  sections 2 and 3); the realdata twin of a test reads the member of the same
  name from the day's archive (`tests/poolDayFile.m`), and `make_excerpts.m`
  cuts from that member. SOURCES.json's `source` names the archive (its kind
  noLRI, LRI or ACX as `*`) and the member.
- **Licence**: NASA Earth Science Data and Information Policy (the GRACE-FO
  file header's `license:` field): NASA data carry no restriction on reuse.
  GRACE-FO is a joint mission of NASA and GFZ; the data are NASA/JPL's, served
  by GFZ's ISDC (cite the `id` DOI of the file header). The ITSG products
  (TU Graz) are not excerpted: their licence states no redistribution terms,
  so the test that reads them (`TestIntegrationRealData/realDayAgainstItsg`) is
  `realdata` only. See `THIRD_PARTY_NOTICES.md` at the repository root.

The source day files are documented by their owner, gracefoReading
(`docs/DATA_POOL.md` section 6 there).

<!-- table: written by make_excerpts.m -->

| File | Cut (GPS s of day) | Records | Bytes | Source SHA-256 | Read by |
|---|---|---|---|---|---|
| `GRACEFO/L1B/RL04/2020/2020-01-18/ACT1B_2020-01-18_D_04.txt` | 17000-86400 | 1230 | 204715 | `313e5a60e26cf3ef092230a8f8391852741758a3c55334f9f4a195fefc3983a6` | TestDefectCatalogue/dc1SafeMode |
| `GRACEFO/L1B/RL04/2020/2020-01-19/ACT1B_2020-01-19_D_04.txt` | 0-86400 | 0 | 5242 | `5e73601d53c8b78d3e4747863b6e00bee54c0ce0d89b74ee6576ed3595f4486a` | TestDefectCatalogue/dc1SafeMode |
| `GRACEFO/L1B/RL04/2020/2020-01-22/ACT1B_2020-01-22_D_04.txt` | 0-45000 | 1615 | 266907 | `98be43d4b459efeef20940b8123212b8890707c337047d9f3229cad757d409b4` | TestDefectCatalogue/dc1SafeMode |
| `GRACEFO/L1B/RL04/2020/2020-01-14/KBR1B_2020-01-14_Y_04.txt` | 78000-86400 | 830 | 209711 | `2b4a51bb0b62c7fd5c371acf7de69e450af57bed914aea97a490aaede3fd5e10` | TestDefectCatalogue/dc2DayBoundaryGap, TestDefectCatalogue/dc4SnrDrop |
| `GRACEFO/L1B/RL04/2020/2020-01-15/KBR1B_2020-01-15_Y_04.txt` | 0-6000 | 265 | 72236 | `7a8ccac932afb6cccae396bdf9f4b807bbfd76f82b1f183e3e2ce15006769a37` | TestDefectCatalogue/dc2DayBoundaryGap |
| `GRACEFO/L1B/RL04/2020/2020-01-08/KBR1B_2020-01-08_Y_04.txt` | 70000-83000 | 2299 | 569157 | `9b10159338138b4d982a7e118dfd6ba982c6098a696869d86cfa1841f6cb0aea` | TestDefectCatalogue/dc3GapsInsideADay |
| `GRACEFO/L1B/RL04/2020/2020-07-09/KBR1B_2020-07-09_Y_04.txt` | 80000-86400 | 1088 | 273705 | `1802fc520321d678c1cd59842afa6a0a3670db0ec76ab50ad49e1922e0d2fc47` | TestDefectCatalogue/dc3GapsInsideADay, TestDefectCatalogue/dc5KbrPhaseBreak |
| `GRACEFO/L1B/RL04/2020/2020-07-12/KBR1B_2020-07-12_Y_04.txt` | 59000-64000 | 1000 | 252028 | `62a48e795f24e07b7a606c103a14c3d384d32723ad8bc044f27495092f9143e4` | TestDefectCatalogue/dc4SnrDrop |
| `GRACEFO/L1B/RL04/2020/2020-07-01/KBR1B_2020-07-01_Y_04.txt` | 12000-15000 | 455 | 119127 | `48e70220ec5eed57f50ea586affd6a5c501dbd7aa7d1f87edbbcc9f392d22817` | TestDefectCatalogue/dc5KbrPhaseBreak |
| `GRACEFO/L1B/RL04/2020/2020-01-08/ACT1B_2020-01-08_C_04.txt` | 68400-72000 | 3600 | 595392 | `678ac3df082045bd6f2df298b549ec86bb6bc80ef17892a8e9f12f745aef8677` | TestDefectCatalogue/dc6ClockExtrapolationReported |
| `GRACEFO/L1B/RL04/2020/2020-01-09/KBR1B_2020-01-09_Y_04.txt` | 0-3600 | 702 | 178787 | `1c9f848038ff30f6750c5a6ca58e540c870ee068ccb39a854efd1ac239c05ff5` | TestDefectCatalogue/dc7TimeTagBiasReported |
| `GRACEFO/L1B/RL04/2020/2020-01-04/THR1B_2020-01-04_D_04.txt` | 61200-64800 | 54 | 22725 | `1f827e2d7e695fe90fc0306d6428c17970e14ae03a95f79d069160564ab77b88` | TestDefectCatalogue/dc8ThrusterHeavyDay, TestTemplates/realThrusterDay |
| `GRACEFO/L1B/RL04/2020/2020-01-04/ACT1B_2020-01-04_D_04.txt` | 61200-64800 | 3600 | 587883 | `f98c3056a4484b0dcd642f5fafdeb08b17c87426d95a840a81d9b8e612db3bae` | TestDefectCatalogue/dc8ThrusterHeavyDay, TestTemplates/realThrusterDay |
| `GRACE/L1B/JPL/RL02/2008/2008-07-02/ACC1B_2008-07-02_A_02.dat` | 0-3600 | 3600 | 282744 | `305442be4dbc4ca83630a33185558a0423d7c580e7653c2182c9e9e5819156a5` | TestIntegration/classicDaysEndToEnd |
| `GRACE/L1B/JPL/RL02/2008/2008-07-02/ACC1B_2008-07-02_B_02.dat` | 0-3600 | 3600 | 282744 | `475b974fe1caaa9be0214d3b836eb85972bd0036b297a823a7f1c6870ea4dea6` | TestIntegration/classicDaysEndToEnd |
| `GRACE/L1B/JPL/RL02/2008/2008-07-02/THR1B_2008-07-02_A_02.dat` | 0-3600 | 46 | 13418 | `2396a72794a524d2e0c6b8a221fab1ca26c35fcbb55a1fdc4eb60562ba18c0b0` | TestIntegration/classicDaysEndToEnd |
| `GRACE/L1B/JPL/RL02/2008/2008-07-02/THR1B_2008-07-02_B_02.dat` | 0-3600 | 81 | 19683 | `73b5be9bc9ca5042306ed9b03fd45fb7fc0176ea6802f138fd96247a71510394` | TestIntegration/classicDaysEndToEnd |

Total: 17 files, 3956204 bytes (3.77 MB).
