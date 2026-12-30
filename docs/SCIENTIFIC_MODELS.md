# Scientific model — volumetric titration

## Reaction and stoichiometry

The active mission models a monoprotic strong acid titrated with a strong base:

\[
\mathrm{HCl + NaOH \longrightarrow NaCl + H_2O}
\]

The stoichiometric ratio is 1:1. At equivalence:

\[
n_{\mathrm{HCl,initial}} = n_{\mathrm{NaOH,delivered}}
\]

and:

\[
C_{\mathrm{HCl}} =
\frac{C_{\mathrm{NaOH}}V_{\mathrm{eq}}}{V_{\mathrm{HCl}}}
\]

The calibrated aliquot is 25.0 mL and the standard NaOH concentration is 0.100 mol/L.

## Dynamic pH

scripts/science/titration_chemistry.gd calculates pH from the acid moles and hydroxide moles currently in the titration flask and the actual total liquid volume. It uses the excess strong-acid concentration before equivalence, neutral pH at ideal equivalence and excess hydroxide concentration after equivalence. The pH calculation runs as titrant is delivered; the liquid colour changes when phenolphthalein crosses the model transition pH of 8.2.

Water added to the flask appears in the total-volume term. It does not alter the acid-mole term. Consequently dilution changes instantaneous concentration and pH but cannot change the amount of NaOH required for equivalence.

## Measurement model

The burette delivers at the nominal stock concentration only when it has been conditioned. The simulation explicitly models:
- residual water diluting the effective NaOH concentration;
- a tip bubble consuming burette displacement before liquid reaches the flask;
- liquid draining from a funnel left in place after the initial reading;
- a basic residue in an unclean flask;
- view-angle-dependent meniscus parallax;
- a short aliquot when the pipette filler is not used;
- excess hydroxide when the endpoint is overshot.

A titre is the difference between final and initial indicated burette readings. The result requires two successive titres whose absolute difference is at most 0.10 mL. Final error is the relative difference between the calculated concentration and the simulated bottle value.

## Assumptions and limitations

This teaching model assumes ideal strong-electrolyte behaviour and a 25 °C reference condition. It does not apply activity coefficients, a full equilibrium solver, CO₂ uptake, temperature variation, real glass calibration uncertainty or a measured phenolphthalein absorbance curve. The 8.2 transition is a simplified visual endpoint rule. The hidden transfer fault and numerical error magnitudes are designed to make technique consequences observable in the learning experience; they are not empirical failure distributions.
