# Research archive — open data sources and provenance

> **Scope note:** This register documents the preserved research-data archive under `data/experimental/`. Several of these datasets and science engines now power selectable lessons in the ten-room student catalogue: the pendulum, diffusion, reaction kinetics, NOAA CO₂, earthquake, OpenFlume PIV, NASA exoplanet and battery OCV worlds. Other preserved files remain as reference or regression material. The archive is retained for traceability and regression tests.

Only sources with identifiable origin and reusable terms are bundled. Every observation file has an adjacent README and applicable licence notice. Measured values are never blended into calculated model series without a clear label.

| Discipline | Source | Licence / source terms | Included material and transformation |
|---|---|---|---|
| Pendulum physics | Enze Xu et al., Damped Pendulum Dataset: https://github.com/EnzeXu/Damped_Pendulum_Dataset | Apache-2.0 | Original 6,000-row PASCO sensor CSV included unchanged. |
| Beam engineering | ARTS Laboratory cantilever free-vibration data: https://github.com/ARTS-Laboratory/dataset-free-vibration-of-cantilever-beam | CC BY-SA 4.0 | Every 40th row of the original 1,177,599-row acceleration measurement; 29,440 source samples, raw time/acceleration values preserved. Separate cantilever acceleration reference only. |
| Chemistry | NIST Chemical Kinetics Database, Bentz/Striebel/Olzmann acetaldehyde shock-tube experiment, record 2008BEN/STR6120-6124:2 | NIST database record; check current NIST terms for larger extracts | Published Arrhenius fit and the 17 NIST tabulated rate values, which NIST labels as calculated from that fit; not raw detector readings. |
| Biophysics | Bathe-Peters et al. (2020), Alexa 647 diffusion measurements: https://doi.org/10.1016/j.dib.2019.105063 | CC BY 4.0 | Three measured diffusion coefficients with published standard deviations from Table 1. |
| Climate science | NOAA Global Monitoring Laboratory CO₂ trends: https://gml.noaa.gov/ccgg/trends/ and NOAA ERDDAP | NOAA GML CC0 1.0 / U.S. Government data; cite NOAA and Scripps contributions | Monthly Mauna Loa and global marine-surface CSV files preserved in source column format. Invalid/sentinel observations are excluded from calculations, not rewritten in source files. |
| Geoscience | Live Atlas “USGS Earthquake Catalogs in CSV”, derived from USGS ComCat: https://github.com/liveatlasearth/earthquake-catalogs | CC BY 4.0 | Worldwide M6+ preferred-magnitude catalogue snapshot frozen 29 October 2026: 14,477 events plus header. Source event values preserved; sampled only for display. |
| Hydraulics | Brown University Harris Lab OpenFlume PIV measurements: https://github.com/harrislab-brown/OpenFlume | CC BY-SA 4.0 | Seven original 58-row PIV speed-sweep profiles concatenated. Only source-condition code and row ordinal were added; measurements and standard deviations are unchanged. |
| Astronomy | NASA Exoplanet Archive, Planetary Systems Composite Parameters (PSCompPars): https://exoplanetarchive.ipac.caltech.edu/ | NASA archive public-data portal; no blanket CC0 claim is made here for underlying literature parameters | Fixed 3 November 2026 snapshot of 6,451 confirmed-planet rows with selected archive fields. Exact query, source snapshot and composite-parameter cautions are beside the CSV. |
| Electrochemistry | Voicila et al., 24-hour raw OCV relaxation dataset, IEEE DataPort DOI https://doi.org/10.21227/651q-8v82 | CC BY 4.0 | All 16 original charge/discharge CSVs included unchanged: 30 measured OCV traces across eight cells and six chemistries, with 1,441 samples per trace at one-minute intervals. |

## Evidence integrity rules

- A plotted equation or analytical trajectory is a **model calculation**, not experimental data.
- A processed/fit-derived reference series is not raw detector data. NIST's table values are explicitly labelled as calculated from its Arrhenius fit.
- Cantilever acceleration does not directly validate simply supported static beam bending.
- Alexa 647 diffusion measurements are not measurements of the idealised 1D concentration-step profile.
- NOAA MLO monthly observations are a station series; the global marine-surface mean is a different product.
- Earthquake catalogues are observational records, not earthquake prediction systems.
- OpenFlume source rows have no coordinate field. Row order must never be mislabelled as a physical depth or channel coordinate.
- NASA PSCompPars is a composite population table; parameters for one planet may originate from different references and need not form one self-consistent solution. The bundled snapshot is fixed-date, not live.
- Battery data are measured OCV readings after the source/load is disconnected. An unavailable cell/SOC/conditioning combination must not be interpolated or synthesized.
- The OpenFlume derived concatenated CSV remains CC BY-SA 4.0; preserve attribution and ShareAlike terms.
- No 3D apparatus is advertised as a photogrammetry scan. The current 3D laboratory apparatus is a labelled schematic visual aid.
