# RIGOR XR — contributor and integration contract

## Product scope

The primary first-person mission is **The Mystery Bottle**. The player determines an unknown HCl concentration using 0.100 mol/L NaOH, demonstrates volumetric technique, explains dilution, obtains two concordant titres, enters the answer on a physical keypad, restores power, completes an unseen transfer case, sorts waste and cleans the glassware. The same furnished lab also contains an optional, independent **Station B — Liquid–Liquid Separation** practical using a separating funnel. Station B does not replace or merge into the titration state machine.

Mission actions are performed on objects in the 3D laboratory. Do not reintroduce experiment sliders, a Run Model button, a shock tube, a reaction-kinetics model, the RISE/FALL/SAME pad, a multi-mission dashboard or menu-driven mission steps.

The main project scene is scenes/main.tscn. Desktop and Android OpenXR share the same laboratory scene, titration state machine and independent separation-station state machine.

## Chemistry contract

- The titration is monoprotic strong acid/strong base chemistry: HCl + NaOH → NaCl + H₂O.
- Standard titrant concentration is 0.100 mol/L NaOH.
- The primary unknown HCl sample is simulated at 0.0840 mol/L; the transfer unknown uses a different value and a seeded hidden technique fault.
- pH is calculated from current acid moles, current hydroxide moles and total liquid volume. Do not replace it with a pre-authored progress curve.
- Phenolphthalein is modelled as pink from pH 8.2.
- Water added to the flask changes concentration and instantaneous pH, but not HCl moles or the equivalence titre.
- Mistakes must remain observable in the numerical state and in the action/mistake report. Never weaken science or acceptance tests to hide a fault.

## Liquid-liquid separation contract

- Station B separates a water/vegetable-oil pair as immiscible phases. Teaching reference densities are 0.998 g/mL for water and 0.910 g/mL for vegetable oil.
- Oil is the upper phase; water is the lower phase.
- Require a secured stopper and closed stopcock before inversion. Vent briefly while inverted and pointed away from people.
- Return upright and allow a clear interface to settle before removing the stopper.
- Remove the stopper and position the aqueous receiver before drainage. Drain the lower phase first and close as the interface reaches the tap. The upper oil phase is transferred through the funnel mouth into its own receiver.
- Keep Station B in its own state machine and action namespace (`separation_*`). Do not alter Mystery Bottle stoichiometry, case state or teacher report to support it.
- Density, settling interval and drain rate are simplified teaching values, not empirical assay values or a CFD model.

## Safety and sensory claims

The project is a software simulation. It is not a live chemical lab, safety procedure or certification of laboratory competency. The mission teaches virtual PPE and volumetric technique only. Never suggest handling real HCl/NaOH based on this simulation.

Nemotron sensory features are substitute cues. They do not reproduce smell, heat or real liquid resistance. Keep any sensory cue optional and captioned.

## Runtime contract

| Path | Purpose |
|---|---|
| scenes/main.tscn | Single game entry |
| RIGORChemistryGame/Player | Desktop first-person controller |
| RIGORChemistryGame/Lab | Antigravity furnished room plus GPT titration runtime |
| Lab/TitrationMission | Procedure state, chemistry, trials, diagnosis and progression |
| Lab/ExperimentApparatus/BuretteAssembly | Burette glass, NaOH visual and scale marks |
| Lab/ExperimentApparatus/TitrationFlask | Flask and live indicator solution |
| Lab/ExperimentApparatus/BenchKeypad | Physical concentration entry keys |
| Lab/SpatialLearningStage/ChemistryPowerRelay | Mission power state |
| RIGORChemistryGame/SenseLayer/ChemistrySenseRuntime | Nemotron-owned senses mount |
| RIGORChemistryGame/Audio | Stable audio mount |

The full path and signal contract is in docs/TITRATION_SPEC.md.

## Ownership boundaries

**GPT — gameplay, science, UI, tests and CI**
- scripts/game/
- scripts/science/
- scripts/lab/lab_environment.gd
- scripts/lab/titration/
- scripts/lab/separation/
- scripts/catalog/
- scripts/player/
- scripts/ui/
- tests/
- .github/workflows/
- product documentation, AGENTS.md and docs/handoff/gpt.md

**Antigravity — scenes, models, textures, shaders and interaction**
- scenes/
- assets/models/
- assets/textures/
- shaders/
- scripts/interaction/
- Antigravity asset provenance in assets/licenses/antigravity.csv

**Nemotron — audio and senses**
- scripts/audio/
- scripts/senses/
- scenes/senses/
- Nemotron asset provenance in assets/licenses/nemotron.csv

Do not edit another owner's folders without explicit cross-agent coordination. Stable node names, public methods and signals are integration contracts; agree on changes before moving them.

## Change discipline

- Start from the newest main commit and use a descriptive branch.
- Never force-push; use expected-head checks on ref updates.
- Keep tests strict. Fix the implementation rather than weakening assertions.
- Screenshots must come from the running game. Never commit Blender previews, placeholders or fabricated UI shots as gameplay.
- Do not claim a physical Windows PC or headset test unless it was actually completed.
- Update docs/handoff/gpt.md after major integration or release work.

## CI gates

The validation workflow must complete Godot import, chemistry unit tests, active-scene contract tests, the full titration playthrough, runtime gameplay screenshot capture, Windows x86_64 export and Android ARM64 OpenXR APK export. A PR is merged only after its required checks are green for its current head SHA.
