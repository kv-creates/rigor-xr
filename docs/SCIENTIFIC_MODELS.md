# Learning-world models and research boundaries

This document describes the ten worlds visible in the current student-facing RIGOR XR catalogue. The latter six use bundled source datasets or source-bounded models. Each visualisation retains the evidence boundary described below.

## 1. City Under Rain — simplified urban water balance

Learners explore a schematic one-hectare neighbourhood and change rainfall depth, storm duration, hard-surface area, green infrastructure, soil infiltration, drainage capacity and detention storage.

The local model tracks the storm-water balance between runoff, infiltration, drainage and storage. The 3D neighbourhood is a designed teaching scene; its visual response illustrates the model output rather than representing a surveyed location.

**Boundaries:** this is not a calibrated hydrological model, surveyed catchment, site-specific drainage design or flood forecast. Results are educational and depend on the simplified assumptions exposed in the application.

## 2. Bridge Builder — idealised elastic beam bending

Learners change bridge span, load, material stiffness and section property. The apparatus displays a segmented I-section beam, supports, a load stack and a deflection indicator.

The model is based on the Euler–Bernoulli small-deflection relationship for a simply supported beam with a central point load:

\[
\delta_{\max}=\frac{PL^3}{48EI}
\]

where \(P\) is load, \(L\) is span, \(E\) is Young's modulus and \(I\) is the second moment of area.

**Boundaries:** the model assumes linear elasticity and small deflection. Displayed deflection is visually scaled to remain legible. It is not structural design, code compliance or a safety assessment.

## 3. The Moving Swing — finite-amplitude pendulum

Learners change rope length, initial angle and gravitational acceleration. The apparatus animates the pendulum using the selected model conditions.

The small-angle reference period is:

\[
T_0=2\pi\sqrt{\frac{L}{g}}
\]

For finite starting angles, the model uses the amplitude-dependent period and a numerical trajectory. The idealised model does not include air drag, pivot friction or rope elasticity.

**Boundaries:** this is a teaching model, not a calibrated mechanical experiment or a measurement of a real swing.

## 4. Particle Playground — diffusion field

Learners change the diffusivity, spatial domain, initial concentration and elapsed time. A concentration field is calculated locally and represented by a 3D cloud / chamber visualisation.

The conceptual basis is Fick's second law:

\[
\frac{\partial C}{\partial t}=D\frac{\partial^2 C}{\partial x^2}
\]

where \(C\) is concentration, \(t\) is time, \(D\) is diffusivity and \(x\) is position.

**Boundaries:** the chamber is schematic and the visual markers represent the calculated concentration field. They are not individual tracked particles, microscopy data or live sensor readings.

## 5. Reaction Kinetics — temperature-dependent reaction rate

Learners change the chamber temperature within the range covered by the source kinetics fit. The science adapter evaluates the fitted Arrhenius-style relation and updates the reaction-rate indicator.

**Boundaries:** the chamber is a schematic, not a live chemical reaction or a safety prediction. The rate constants follow the bundled source table/fit and its stated units; they are not a universal chemistry engine.

## 6. The CO₂ Record — NOAA atmospheric observations

Learners select a baseline year and compare its Mauna Loa station record with the latest bundled monthly observation. The source visualisation also distinguishes the station series from NOAA's global marine-surface monthly mean.

**Boundaries:** the world reports observations from a fixed bundled dataset. Mauna Loa is a station record, not a global average; this is not a climate projection or a live NOAA connection.

## 7. Earthquake Atlas — historical event catalogue

Learners choose a starting year and minimum magnitude. The adapter filters the bundled USGS-ComCat-derived snapshot and updates the globe markers and event summary.

**Boundaries:** the source is a historical catalogue snapshot, not an earthquake prediction or hazard forecast. Detection, review practices, magnitude scales and global network coverage change across the time series.

## 8. OpenFlume Flow — measured PIV profile

Learners select one of the seven source condition codes. The adapter reads the 58 measured horizontal-velocity samples for that condition and redraws the profile.

**Boundaries:** the x-axis is source sample order because the supplied CSV has no physical coordinate field. The error values are source-reported standard deviations, not confidence intervals or standard errors. No synthetic CFD field is generated.

## 9. Exoplanet Archive — confirmed planet population

Learners filter a fixed NASA Exoplanet Archive PSCompPars snapshot by discovery year, method, planet radius and orbital period. The atlas selects representative real catalogue rows.

**Boundaries:** PSCompPars is a composite table and some parameters within a planet row can come from different literature references. The archive has discovery and detection biases; the illustrative 3D planet sizes and orbital positions are not to scale.

## 10. Battery Recovery — measured OCV relaxation

Learners select a cell, charge/discharge conditioning and a SOC trace that exists in the selected source CSV. The adapter reads the one-minute samples across the 24-hour open-circuit-voltage relaxation record.

**Boundaries:** only measured cell/SOC/conditioning combinations are allowed. Missing traces are rejected, not interpolated. The data do not estimate state of health, remaining useful life or battery safety.

## Model integrity

- A computed value is not an experimental measurement.
- The rendered apparatus is a schematic learning aid, not a physical scan.
- Model assumptions and limits should be read with each result.
- No real-world engineering, flood-risk or safety decision should be made from the prototype.

## Preserved research engines and datasets

The repository also retains earlier specialist science engines and their sourced datasets under `data/experimental/`. These files support internal regression checks and preserve source provenance; they are used by the ten playable student-facing worlds or by their internal reference/validation paths. The historical modules are deliberately distinguished from the current product.

See [Open Data Sources](OPEN_DATA_SOURCES.md) for dataset provenance, transformations and licence notes. Each dataset subfolder includes its own source README and any applicable licence file.
