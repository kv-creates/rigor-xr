# Open data register and provenance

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

## Evidence integrity rules

- A plotted equation or analytical trajectory is a **model calculation**, not experimental data.
- A processed/fit-derived reference series is not raw detector data. NIST's table values are explicitly labelled as calculated from its Arrhenius fit.
- Cantilever acceleration does not directly validate simply supported static beam bending.
- Alexa 647 diffusion measurements are not measurements of the idealised 1D concentration-step profile.
- NOAA MLO monthly observations are a station series; the global marine-surface mean is a different product.
- Earthquake catalogues are observational records, not earthquake prediction systems.
- OpenFlume source rows have no coordinate field. Row order must never be mislabelled as a physical depth or channel coordinate.
- The OpenFlume derived concatenated CSV remains CC BY-SA 4.0; preserve attribution and ShareAlike terms.
- No 3D apparatus is advertised as a photogrammetry scan. The current 3D laboratory apparatus is a labelled schematic visual aid.
