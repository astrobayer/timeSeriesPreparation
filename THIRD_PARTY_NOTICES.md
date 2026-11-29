# Third-party notices

## Test excerpts of GRACE-FO and GRACE Level-1B data (`tests/data/excerpts/`)

Since 2.0.0 the repository holds small excerpts of real Level-1B files, cut by
`tests/data/make_excerpts.m` and recorded file by file (source SHA-256, cut,
excerpt SHA-256) in `tests/data/SOURCES.json` and `tests/data/excerpts/README.md`.
Only the header fields that state the record count and the time span were changed;
everything else is the upstream content.

- **GRACE-FO Level-1B RL04** (NASA/JPL, GRACE Follow-On Science Data System; served by
  GFZ's ISDC and NASA PO.DAAC). The files' header names the licence: the
  NASA Earth Science Data and Information Policy
  (<https://science.nasa.gov/earth-science/earth-science-data/data-information-policy>),
  under which NASA Earth science data carry no restriction on reuse.
  GRACE-FO is a joint mission of NASA and the German Research Centre for
  Geosciences (GFZ). Cite: GRACE-FO Level-1B, doi:10.5067/GFJPL-L1B04.
- **GRACE Level-1B RL02** (NASA/JPL; served by GFZ's ISDC), under the same NASA
  policy. GRACE was a joint mission of NASA and the German Aerospace Center (DLR).

Not excerpted: the ITSG (TU Graz) operational products. Their README grants use
for any application and asks for an acknowledgement, but states no terms for
redistribution, so the test that reads them runs on the user's own copy only
(`TestIntegrationRealData`, tag `realdata`).
