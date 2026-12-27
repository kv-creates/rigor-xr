# NASA Exoplanet Archive — Planetary Systems Composite Parameters snapshot

## Provenance

- Source: NASA Exoplanet Archive, Planetary Systems Composite Parameters table (`pscomppars`).
- Download date recorded by the upstream snapshot: **2026-11-03**.
- Source table rows: **6,451 confirmed planets** (header excluded).
- Data portal: https://exoplanetarchive.ipac.caltech.edu/
- Table definition: https://exoplanetarchive.ipac.caltech.edu/docs/API_TD_columns.html
- TAP query documentation: https://exoplanetarchive.ipac.caltech.edu/docs/TAP/usingTAP.html
- Snapshot query: `select pl_name,disc_year,discoverymethod,disc_facility,pl_rade,pl_orbper,sy_dist,pl_eqt from pscomppars`.
- Original CSV is preserved unchanged in this folder.

## Columns

| Field | Meaning | Unit |
|---|---|---|
| `pl_name` | Archive planet designation | text |
| `disc_year` | Discovery year | year |
| `discoverymethod` | Archive discovery method | category |
| `disc_facility` | Discovery facility | text |
| `pl_rade` | Planet radius | Earth radii |
| `pl_orbper` | Orbital period | days |
| `sy_dist` | Distance to the planetary system | parsecs |
| `pl_eqt` | Planet equilibrium temperature estimate | kelvin |

## Interpretation and limitations

The PSCompPars table is designed for population-level analysis and has one composite row per planet. NASA cautions that parameters in a row can be drawn from different source references and may not form a single self-consistent published solution. The mission therefore presents this as a discovery-population catalogue, not a fully reconstructed physical system or a replacement for the individual cited papers.

The app filters actual catalogue entries and plots planet radius against log-transformed orbital period. The logarithm is only a display transform; the stored source period remains in days. Discovery counts are groupings of catalogue rows, not forecasts. Missing radii or periods are excluded from the scatter plot and are never imputed.

The 3D orbital atlas selects real archive rows and uses logarithmic visual spacing so very different orbital periods can be inspected together. Apparent orbital spacing, planet size, and layout are **not to scale** and are not a physical simulation of orbital phase or a claim that those planets share one star.

## Data status

This file is a reproducible fixed snapshot, not a live connection. The original NASA archive continues to update. Use the NASA TAP service and exact query above to retrieve a newer table; record a new download date and source-row count rather than silently overwriting this snapshot.

NASA Exoplanet Archive is operated by the California Institute of Technology / IPAC with support from NASA. This repository includes the public archive table extract only; it does not copy the third-party upstream site's source code, HTML, styles, images, or assets.
