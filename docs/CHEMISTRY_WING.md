# Chemistry Wing — implementation and evidence

## Mission flow

The live build is a single Chemistry investigation. It launches directly into a furnished laboratory. The player commits RISE / FALL / SAME using the physical pad, runs a temperature-dependent Arrhenius fit, practises handling the separate training beaker, explains evidence, solves the 1700 K transfer prompt, and restores the relay after mastery.

## Scientific basis

The shock-tube learning model cites NIST Chemical Kinetics Database, Standard Reference Database 17, record **2008BEN/STR6120-6124:2**:

- Reaction: CH₃CHO → CH₃· + HCO·.
- Source paper: Bentz, T.; Striebel, F.; Olzmann, M. (2008), “Shock-tube study of the thermal decomposition of CH₃CHO and CH₃CHO+H reaction,” *The Journal of Physical Chemistry A*, 112, 6120–6124.
- Source interval: 1250–1650 K at 2.90 bar.
- Arrhenius constants: A = 2.8 × 10¹⁴ s⁻¹ and Ea = 309049 J/mol.
- Gas constant in the adapter: R = 8.314462618 J mol⁻¹ K⁻¹.

The bundled 17-point reference series contains values NIST labels as calculated from the published Arrhenius expression. It is not presented as 17 independent detector measurements. The model refuses temperatures outside the 1250–1650 K fit interval. 1700 K is a transfer question about the boundary of the evidence, not a validated model evaluation.

Primary source: [NIST record 2008BEN/STR6120-6124:2](https://kinetics.nist.gov/kinetics/Detail?id=2008BEN%2FSTR6120-6124%3A2). See the [dataset note](../data/experimental/chemistry/README.md) and [scientific model boundary](SCIENTIFIC_MODELS.md).

## Apparatus and interactions

- **Shock tube:** sealed side-on reaction apparatus used to anchor the temperature/rate lesson.
- **Prediction pad:** three separate physical RISE, FALL and SAME controls. The run remains gated until a prediction is committed.
- **Temperature control and Run station:** changes the fit input only within the supported interval and routes experiment execution through the HUD and science adapter.
- **Preparation beaker:** a separate grab/pour training prop. Its purple sample is illustrative; it is not an actual acetaldehyde sample and is not the reaction vessel.
- **PATCH robot:** opens offline deterministic misconception guidance related to the latest wrong response.
- **Power relay:** changes to POWER RESTORED only after the Field Check is complete and local mastery evidence is saved.

## Sense Layer and sound

The Sense Layer shows a simulated vapour cue, captions, procedural sound and optional haptics. The virtual hand-lag cue affects only the rendered hand mesh; it does not change the tracked controller or claim real fluid resistance. No real smell or heat is generated. The sample interaction teaches wafting from a distance and warns never to sniff an unknown vapour directly.

Active audio cues are generated procedurally by original runtime code. The 17 placeholder WAV files from the source audio branch were not included because they were not licensed recordings.

## Furnished room asset

The active room is assets/models/chemistry_lab/rigor_chemistry_lab.glb, built by the Antigravity Blender source in the same directory. Its committed manifest records:

- 8.8 × 8.8 × 3.2 m room envelope.
- 45 unique model types.
- 114 placed props.
- 459 exported mesh objects.

These are authored asset and manifest counts, not a claim that all mesh objects are distinct or interactive. The GLB is committed, so Blender is not needed for a normal import or export.

## Automated and physical QA

The CI suite checks the active scene and model, then plays the whole learner flow through the gameplay event and UI methods. The capture script generates final screenshots from the running main scene. See [QA and release](QA_RELEASE.md) and [Known Limits](KNOWN_LIMITS.md).

No physical Windows PC or Android/OpenXR headset acceptance session is claimed by the CI automation.
