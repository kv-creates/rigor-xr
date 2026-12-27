# Open scientific data sources

RIGOR distinguishes source data, model calculations, and illustrative geometry. The table below records open datasets relevant to each discipline. The pendulum CSV is bundled unchanged. The chemistry mission uses one cited NIST reaction record and its published fit; the other entries are source references for future evidence-backed mission expansions. No third-party dataset is silently copied or relabelled.

| Discipline | Open source | Licence | Current use in RIGOR |
|---|---|---|---|
| Physics — pendulum | Enze Xu et al., Damped Pendulum Dataset, PASCO sensor traces: https://github.com/EnzeXu/Damped_Pendulum_Dataset | Apache-2.0 | One original 6,000-row CSV is bundled unchanged and plotted as measured reference evidence. |
| Engineering — beam | ARTS Laboratory, free-vibration measurements of a cantilever beam: https://github.com/ARTS-Laboratory/dataset-free-vibration-of-cantilever-beam | CC BY-SA 4.0 | Source reference only. It is a cantilever vibration experiment, not the same boundary/loading case as RIGOR's simply supported static beam equation; do not claim it validates that model. |
| Chemistry — reaction kinetics | NIST Chemical Kinetics Database, Yang et al. (1994) shock-tube rate record for O₂ + H → OH + O: https://kinetics.nist.gov/kinetics/Detail?id=1994YAN%2FGAR449-453%3A2 | Public NIST Standard Reference Database record; check NIST usage terms before bulk redistribution | The mission uses the published Arrhenius fit and NIST tabulated values from that record. These table values are calculated from the fitted expression, not independent raw measurements. |
| Biology — diffusion | Bathe-Peters et al., linescan microscopy data for measuring diffusion coefficients: https://doi.org/10.1016/j.dib.2019.105063 | CC BY 4.0 | Source reference only. The current Fickian model is a simplified continuum teaching case and is not fitted to this dataset. |
| Biology — diffusion coefficients | Lozoya et al., diffusion coefficients of molecules in different fluids: https://plos.figshare.com/articles/dataset/_Diffusion_coefficients_m_2_s_of_various_molecules_in_various_fluids_/1475884 | CC BY 4.0 | Open literature reference for plausible diffusivity ranges; not bundled as an input table in this release. |

## Data policy

1. Never generate fake sensor traces and call them measured.
2. Never use a dataset without recording its authors, canonical source, licence, and relevant acquisition method.
3. Do not mix measured series with theoretical or numerical model output without a visible legend and source label.
4. A dataset that is public is not automatically open-licensed; check the exact licence before vendoring.
5. When a source dataset uses a different physical system, geometry, or boundary condition, describe the difference and do not present it as direct validation.
6. Preserve the upstream file unchanged where possible and retain its licence/attribution.
