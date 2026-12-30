# Chemistry Wing — The Mystery Bottle

## Mission flow

A dark analytical chemistry lab contains a bottle of unknown HCl and standard 0.100 mol/L NaOH. The player wears virtual PPE, conditions and fills the burette, flushes the tip, reads the meniscus, pipettes a 25.0 mL aliquot, adds phenolphthalein, titrates while swirling, and obtains two concordant titres. The final concentration is entered on the physical bench keypad to restore the lab power relay.

After the main result, an unseen transfer bottle tests fault diagnosis. The player must identify its seeded air bubble using the offline repair robot, then sort waste, clean the glassware and export the teacher report.

## Chemistry

The model uses the 1:1 strong-acid/strong-base reaction:

\[
\mathrm{HCl + NaOH \rightarrow NaCl + H_2O}
\]

pH is recalculated from actual acid and hydroxide moles and actual total flask volume. Water added to the flask changes the concentration and instantaneous pH, but does not remove HCl moles or change the equivalence titre. Phenolphthalein is treated as pink at pH 8.2 and above.

For the primary simulated bottle:
- HCl concentration: 0.0840 mol/L.
- HCl aliquot: 25.0 mL.
- Standard NaOH: 0.100 mol/L.
- Ideal equivalence titre: 21.00 mL.

The transfer unknown is a separate simulated concentration and has an intentionally seeded air-bubble fault. Neither sample represents a real chemical supply or measured learner data.

## Technique evidence

The mission records PPE, burette conditioning, funnel placement/removal, bubble flush, start/end meniscus view angle, pipette filler use, aliquot, indicator, swirl actions, stopcock changes, titres, mistakes, diagnostic output, keypad answer, waste sorting and glassware cleaning.

Technique faults affect either the actual chemistry, the indicated measurement or result acceptance. The repair robot is offline and derives its diagnosis from the player's own action history and current apparatus state.

## Evidence files

The teacher clipboard exports:
- user://mystery_bottle_teacher_report.csv
- user://mystery_bottle_teacher_report.html

The report includes each recorded action, case and trial, mistakes with corrective advice, measured titres, submitted/computed concentration and final relative error.

## Boundaries

This is an educational interactive model, not a real titration protocol, chemical-handling guide or qualification of laboratory competence. It assumes ideal 1:1 stoichiometry and simplified strong-acid/strong-base behaviour at a 25 °C reference condition. Indicator colour is a threshold cue rather than a photometric model of a real solution.
