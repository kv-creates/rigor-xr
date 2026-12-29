# Learning-world models and research boundaries

This document describes the four worlds visible in the current student-facing RIGOR XR catalogue. It intentionally does not present the preserved research archive as additional learning worlds.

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

## Model integrity

- A computed value is not an experimental measurement.
- The rendered apparatus is a schematic learning aid, not a physical scan.
- Model assumptions and limits should be read with each result.
- No real-world engineering, flood-risk or safety decision should be made from the prototype.

## Preserved research engines and datasets

The repository also retains earlier specialist science engines and their sourced datasets under `data/experimental/`. These files support internal regression checks and preserve source provenance; they are not selectable student-facing worlds in the current four-world catalogue. The historical modules are deliberately distinguished from the current product.

See [Open Data Sources](OPEN_DATA_SOURCES.md) for dataset provenance, transformations and licence notes. Each dataset subfolder includes its own source README and any applicable licence file.
