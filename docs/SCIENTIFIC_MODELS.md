# Scientific models, measurements and validation

RIGOR intentionally separates **source measurements**, **processed source values**, **calculated scientific models**, and **schematic 3D geometry**. A chart's source/reference series is not merged into the model curve. No synthetic sensor time series or invented experiment readings are bundled.

## 1. Physics — finite-amplitude pendulum

**Measured evidence:** Enze Xu et al.'s Damped Pendulum Dataset includes a 6,000-row PASCO PS-3220 rotary-motion sensor trace for a 0.236 m pendulum in an air-only damping condition. The original CSV is included unchanged under Apache-2.0. Its measured angle trace is plotted separately.

**Calculated model:** small-angle period T₀ = 2π√(L/g); finite-amplitude period T = 4√(L/g)K(k), where k = sin(θ₀/2) and K is the complete elliptic integral. K is evaluated using the arithmetic-geometric mean. A fourth-order Runge–Kutta integration solves θ¨ + (g/L)sin(θ) = 0.

**Limits:** ideal point mass, massless inextensible string, no air drag and no pivot friction. The theoretical run is not the same experiment as the damped PASCO trace. No fitted damping parameter is claimed.

## 2. Engineering — simply supported beam

**Calculated model:** an Euler–Bernoulli, linearly elastic, homogeneous, prismatic beam on simple supports with a central point load. Maximum midspan deflection is δmax = PL³/(48EI). The app plots the piecewise deflection curve.

**Measured evidence:** the ARTS Laboratory cantilever dataset is a separate 1,177,599-point free-vibration acceleration record. The included CC BY-SA 4.0 derivative retains every 40th source row (29,440 samples, 640 Hz effective sampling); the plot samples every second row (14,720 plotted points). No values are interpolated, smoothed or offset.

**Critical comparison boundary:** the source measurement is acceleration from a **cantilever** under free vibration. RIGOR's equation is static deflection of a **simply supported** beam under a central point load. They differ in support conditions, excitation and measured variable. The data are a real engineering reference, not a direct validation dataset for the static bending formula.

**Limits:** small deflection, linear elasticity, no shear deformation, no self-weight or plasticity. Educational only; not a structural design or safety tool.

## 3. Chemistry — acetaldehyde thermal decomposition

**Real experiment:** NIST Chemical Kinetics Database, record 2008BEN/STR6120-6124:2, based on Bentz, Striebel and Olzmann (2008), shock-tube study of acetaldehyde thermal decomposition. Reaction: CH₃CHO → CH₃· + HCO·. NIST classifies it as an experimental absolute rate measurement; first-order gas-phase decomposition at 1.30 bar and 1250–1650 K.

**Published fit:** k(T) = A exp(−Ea/RT), with A = 2.8×10¹⁴ s⁻¹, Ea = 309049 J mol⁻¹, and R = 8.314462618 J mol⁻¹ K⁻¹. Users adjust the temperature within the source-reported range.

The included 17-point NIST table is explicitly documented by NIST as **calculated from the experimental Arrhenius expression**. The table values are fit-derived, not independent raw detector readings. RIGOR plots the calculated curve and the table markers separately.

**Limits:** high-temperature gas-phase kinetics; not a room-temperature rate, solution-phase reaction or general chemical predictor. NIST database terms apply; the app includes only the small cited table used for this visualisation, not a mirrored copy of the full database.

## 4. Biophysics — diffusion across a gradient

**Calculated model:** a one-dimensional initial concentration step, solved with a 100-term cosine Fourier series for Fick's second law ∂C/∂t = D∂²C/∂x², with zero-flux boundaries. The domain mean remains C₀/2. This is a deterministic continuum solution, not measured particle movement.

**Measured reference:** Bathe-Peters et al. (2020), Table 1, confocal linescan measurements of Alexa 647 dye diffusion in water-glycerol mixtures. Included measurements: 53 ± 3 μm²/s at 50 wt% glycerol; 17 ± 1 μm²/s at 70 wt%; 2.45 ± 0.05 μm²/s at 90 wt%. The CC BY 4.0 article's reported standard deviations are shown as error bars.

These are a separate room-temperature confocal experiment, not measurements of RIGOR's idealised step-profile run.

## 5. Climate science — NOAA atmospheric CO₂

**Measured records:** NOAA Global Monitoring Laboratory monthly Mauna Loa Observatory (MLO) measurements and NOAA's global marine-surface monthly mean series. The CSVs retain their source columns and numeric precision. The MLO record runs from 1958-03 to 2026-11 in this snapshot; the global monthly record runs from 1979-01 to 2026-09. Both use dry-air mole fraction in ppm.

The app lets the learner select a baseline year, calculates that year's mean from valid monthly observations and compares it with the latest MLO observation. The MLO station record and global marine-surface mean are distinct source series. NOAA's source-processed deseasonalized trend is plotted as a third panel separate from raw monthly MLO observations and the global marine-surface average. Negative sentinel values are missing/quality metadata and are excluded rather than converted to zero.

**Limits:** this is observational analysis. No forecast, emissions scenario or climate projection is generated. Mauna Loa is a station, not a global average; the global record has separate network coverage and uncertainty.

## 6. Geoscience — global earthquake catalogue

**Measured/reviewed source records:** 14,477 worldwide preferred-magnitude M6+ event rows derived from USGS ComCat, in a CC BY 4.0 catalogue snapshot dated 29 October 2026. Source fields include UTC event time, latitude, longitude, depth (when reported), magnitude, magnitude type, place, ComCat event ID, network, review status and update timestamp.

The app filters by start year and minimum magnitude, counts events by year, calculates summary statistics from the selected source rows, and places sampled actual epicentres on the 3D globe. Marker size and colour are derived from reported magnitude. Blank depths remain missing and are not imputed.

**Limits:** event catalogues are not earthquake predictions or hazard forecasts. Historical instrument networks, detection thresholds, magnitude scales, and review practices changed over time. Magnitude types are not perfectly interchangeable. The source snapshot date is shown in the result.

## 7. Hydraulics — OpenFlume PIV profiles

**Measured evidence:** seven 58-row horizontal-velocity profiles from Brown University's Harris Lab OpenFlume PIV speed sweep. The original CSV values (mean horizontal velocity in cm/s and source-reported standard deviation in cm/s) are concatenated into one CC BY-SA 4.0 file with source condition code and row ordinal. All numeric measurements are retained verbatim; no interpolation, smoothing or synthetic CFD values are introduced.

The learner selects one of the source condition codes (09, 13, 17, 22, 27, 33 or 40), and the app plots the 58 measured values with standard-deviation bars.

**Critical coordinate boundary:** the source CSV files contain no physical coordinate column. The x-axis is source row order only. RIGOR does not label this as depth, channel height, wall distance or millimetres. The error bars are the source's reported standard deviation, not confidence intervals or standard errors.

## Validation suite

The automated tests compare implementations against independent equations or source-record values and check source-file integrity:
- pendulum small-angle period limit and deterministic RK4 period;
- Euler–Bernoulli beam midspan reference calculation;
- NIST Arrhenius rate expression and the 17 source table entries;
- diffusion mean conservation and published Alexa 647 values/uncertainties;
- NOAA MLO/global monthly row counts, baseline calculation and realistic source range;
- earthquake catalogue row count, threshold filtering, and actual epicentre sample generation;
- OpenFlume 58-point condition selection and exact first source velocity/standard deviation;
- source CSV row counts, invalid parameters, capsule save/load and omission of the original prediction/outcome;
- desktop app boot, all seven mission entries, HUD creation, world-space XR interface, mission-specific visual roots and return navigation.

These tests do not replace peer review, laboratory calibration, or a physical-headset comfort/performance test.
