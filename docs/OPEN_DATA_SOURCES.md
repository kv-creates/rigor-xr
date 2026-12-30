# Data and scientific source note

## Runtime data

The active Mystery Bottle mission does not read an external dataset or send learner information to a service. Its primary HCl concentration, transfer concentration and injected technique faults are authored simulation parameters used to demonstrate volumetric analysis and validate the in-world procedure.

The titration chemistry is calculated at runtime from the current simulated moles and volumes. No pre-generated pH curve, external chemistry table or cloud model is used.

## Reference chemistry

The reaction and volumetric-analysis relationship are standard introductory analytical chemistry:
- HCl and NaOH react with 1:1 mole stoichiometry.
- The equivalence titre is determined by the initial moles of HCl and the known NaOH concentration.
- Diluting a sample with water changes concentration but not the number of moles of HCl present.
- Phenolphthalein's approximate visual transition is represented by a simplified pH threshold in the simulation.

This document does not claim that the simulated bottle concentrations or technique-error magnitudes are sourced from an experimental data repository.
