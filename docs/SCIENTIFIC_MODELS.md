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

## 3. Chemistry — reaction-coordinate profile

**Inputs:** forward activation barrier Ea (kJ/mol), reaction enthalpy ΔH (kJ/mol), and selected progress (%).

The model constructs a piecewise cubic smoothstep profile with reactants at zero reference energy, transition state at Ea, and products at ΔH. The reverse barrier is Ea − ΔH. This is a transparent conceptual teaching profile. It is not experimental spectroscopy, a measured reaction, an ab initio calculation, or a kinetic rate model. No real-world chemical reaction is claimed.

## 4. Biology — one-dimensional diffusion

**Inputs:** diffusivity D (m²/s), domain length L (m), initial concentration C₀ (relative units), and elapsed time t (s).

The initial condition is a step: C₀ in the left half and zero in the right half. A cosine-series solution is used for Fick's second law with zero-flux boundaries: ∂C/∂t = D∂²C/∂x².

The truncated 100-term Fourier series conserves the domain mean (C₀/2) for the stated no-flux problem. This is a continuum transport teaching model, not measured cellular data, particle tracking, or a clinical prediction.

## Validation cases

The test runner checks:
- Small-angle pendulum limit approaches 2π√(L/g).
- Pendulum real-data file is present and parsed.
- Beam midspan deflection matches the closed-form Euler–Bernoulli equation.
- Reaction-coordinate energy at 50% progress equals the declared transition-state barrier.
- Diffusion domain mean equals C₀/2 for the no-flux step initial condition.
- Missing, out-of-range, non-finite, and unknown inputs are rejected.

These tests validate implementation against equations and source-data integrity. They do not replace peer review, laboratory calibration, or hardware testing.
