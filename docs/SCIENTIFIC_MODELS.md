# Scientific models and validation

This document distinguishes measured evidence from calculated teaching models. All model calculations are deterministic and run locally.

## 1. Physics — simple pendulum

**Inputs:** length L (m), initial angle θ₀ (degrees), gravitational field g (m/s²).

Small-angle approximation: T₀ = 2π√(L/g).

Finite-amplitude period: T = 4√(L/g) K(k), where k = sin(θ₀/2) and K is the complete elliptic integral of the first kind. The implementation evaluates K using the arithmetic-geometric mean (AGM), not a fitted curve. A fourth-order Runge–Kutta integration produces the displayed ideal trajectory from θ¨ + (g/L)sin(θ) = 0.

**Real reference evidence:** the bundled PASCO sensor dataset is a separate measured time-angle trace. See the data README for its authors, acquisition method, source, and Apache-2.0 licence. Do not interpret it as the same run as the ideal model output.

## 2. Engineering — simply supported beam

**Inputs:** span L (m), central point load P (N), Young's modulus E (GPa), second moment of area I (m⁴).

Maximum midspan deflection: δmax = PL³/(48EI).

The curve uses the standard piecewise Euler–Bernoulli elastic deflection expression for a simply supported prismatic beam under a central point load. Assumptions: small deflection, linear elasticity, homogeneous material, no shear deformation, no self-weight, no plasticity. This is not a design code calculation or structural safety assessment.

The repository documents an open cantilever-vibration dataset as a related source, but it is not the same beam support/loading case and is not used to claim direct validation.

## 3. Chemistry — NIST-recorded gas-phase reaction kinetics

**Inputs:** reaction temperature T (K), restricted to the source record's reported experimental range.

The mission uses the NIST Chemical Kinetics Database record for O₂ + H· → ·OH + O·, referencing the shock-tube study by Yang et al. (1994). NIST reports a second-order Arrhenius expression:

k(T) = A exp(−Ea/RT)

with A = 1.26 × 10⁻¹⁰ cm³ molecule⁻¹ s⁻¹ and Ea = 58.7 kJ/mol. The source record reports 1100–3550 K, 2.39–3.53 bar, and argon bath gas. The app plots the fitted rate expression and a separate series of NIST tabulated rate values.

**Important provenance distinction:** the NIST reference markers are tabulated values calculated from the same fitted Arrhenius expression, not independent raw sensor readings. The source record classifies the data as an experimental value with limited review. This is a real, named, high-temperature gas-phase reaction; it must not be generalized to room-temperature or solution chemistry.

Source: NIST Chemical Kinetics Database, record 1994YAN/GAR449-453:2 — https://kinetics.nist.gov/kinetics/Detail?id=1994YAN%2FGAR449-453%3A2 . Bibliographic record: Yang, H.; Gardiner, W.C.; Shin, K.S.; Fujii, N., “Shock tube study of the rate coefficient of H + O₂ → OH + O,” Chemical Physics Letters 231 (1994), 449–453.

## 4. Biology — one-dimensional diffusion

**Inputs:** diffusivity D (m²/s), domain length L (m), initial concentration C₀ (relative units), and elapsed time t (s).

The current educational parameter bounds target molecular/tissue-scale diffusion: D = 10⁻¹² to 10⁻⁸ m²/s, L = 1 μm to 1 mm, with a 200 μm default domain. The initial condition is a step: C₀ in the left half and zero in the right half. A cosine-series solution is used for Fick's second law with zero-flux boundaries: ∂C/∂t = D∂²C/∂x².

The truncated 100-term Fourier series conserves the domain mean (C₀/2) for the stated no-flux problem. This is a continuum transport teaching model, not measured cellular data, particle tracking, or a clinical prediction. Open microscopy and diffusion-coefficient datasets are catalogued in OPEN_DATA_SOURCES.md but are not currently fitted to this model.

## Validation cases

The test runner checks:
- Small-angle pendulum limit approaches 2π√(L/g).
- Pendulum real-data file is present and parsed.
- Beam midspan deflection matches the closed-form Euler–Bernoulli equation.
- Reaction-coordinate energy at 50% progress equals the declared transition-state barrier.
- Diffusion domain mean equals C₀/2 for the no-flux step initial condition.
- Missing, out-of-range, non-finite, and unknown inputs are rejected.

These tests validate implementation against equations and source-data integrity. They do not replace peer review, laboratory calibration, or hardware testing.
