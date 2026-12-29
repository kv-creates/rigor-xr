# Chemistry Wing — implementation and evidence

## Mission

The live reaction-kinetics mission is titled **Chemistry Wing** in the in-game HUD. It is the first detailed RIGOR: Afterhours restoration mission: enter a furnished laboratory, investigate a source-bounded reaction-rate model, prove the prediction and complete the Field Check to restore the wing's power relay.

## Scientific basis

The shock-tube learning model is derived from the NIST Chemical Kinetics Database, Standard Reference Database 17, record **2008BEN/STR6120-6124:2**:

- Reaction: CH₃CHO → CH₃· + HCO·.
- Source paper: Bentz, T.; Striebel, F.; Olzmann, M. (2008), “Shock-tube study of the thermal decomposition of CH₃CHO and CH₃CHO+H reaction,” *The Journal of Physical Chemistry A*, 112, 6120–6124.
- Experimental range represented in the record: 1250–1650 K at 2.90 bar.
- Arrhenius expression: k(T) = A exp(−Ea / RT).
- Parameters: A = 2.8 × 10¹⁴ s⁻¹, Ea = 309049 J/mol; RIGOR evaluates with R = 8.314462618 J mol⁻¹ K⁻¹.

The source CSV preserves 17 tabulated rate values from the NIST record. NIST labels those values as **calculated from the Arrhenius expression**; they are not presented as 17 independent detector measurements. The model is restricted to its documented 1250–1650 K fit range. A 1700 K Field Check prompt is a transfer question about extrapolation limits, not an additional validated model condition.

Primary source: [NIST record 2008BEN/STR6120-6124:2](https://kinetics.nist.gov/kinetics/Detail?id=2008BEN%2FSTR6120-6124%3A2). See also [the bundled dataset note](../data/experimental/chemistry/README.md) and [Scientific Models](SCIENTIFIC_MODELS.md).

## Physical learning loop

1. Inspect the horizontal, sealed shock-tube apparatus on the central island.
2. Predict the effect of a temperature increase with one of three physical switches: **RISE**, **FALL** or **SAME**.
3. Run the model only after the prediction is committed.
4. Observe the rate indicator and model-driven reaction visual cues.
5. Complete three explanation prompts and a 1700 K transfer case.
6. A successful Field Check records mastery locally and changes the room relay to **POWER RESTORED**.

The switches are a required physical interaction. They do not accept free-form typed answers.

## Separate sample-handling activity

The grabbable Chemistry beaker is a separate handling exercise. It includes an illustrative purple sample, visible fill level, bubbles, a tilt-responsive free surface, a pour stream, draining and procedural local audio. It is **not** the acetaldehyde reaction vessel and its fill state is not an input to the NIST shock-tube model.

## PATCH repair station

PATCH is an original Blender-authored maintenance robot. Interacting with its station opens local, rule-based guidance tied to the learner's latest misconception. It does not call a hosted language model or upload learner responses.

## Furnished room asset evidence

The committed source of truth is tools/blender/build_reaction_kinetics_lab.py. CI generates:

- reaction_kinetics_lab.glb — the furnished 12 × 10 × 4 m room and placed props.
- reaction_kinetics_lab_manifest.json — model-builder, placement and mesh counts.

The latest recorded manifest contains 32 unique model builders, 95 placed props and 193 exported mesh objects. A count of exported mesh objects is not the same as a count of unique or independently interactive props.

## Visual evidence

These fixed-camera images are captured from the running Godot room scene, not Blender preview renders:

<p align="center">
  <img src="screenshots/chemistry-lab-cam-a-entry-wide.png" alt="Chemistry Wing entry-wide room view" width="32%">
  <img src="screenshots/chemistry-lab-cam-b-hero-bench.png" alt="Chemistry Wing hero-bench apparatus view" width="32%">
  <img src="screenshots/chemistry-lab-cam-c-opposite-corner.png" alt="Chemistry Wing opposite-corner work-zone view" width="32%">
</p>

The [main-branch workflow](https://github.com/kv-creates/rigor-xr/actions/workflows/validate.yml?query=branch%3Amain) retains original full-resolution capture artifacts for completed builds.

## QA status and boundaries

Automated checks cover project import, science tests, the physical prediction gate, beaker pour interactions, PATCH station presence, room asset generation, fixed-camera and application screenshot capture, and Windows / Android export.

Use the [live main-branch workflow history](https://github.com/kv-creates/rigor-xr/actions/workflows/validate.yml?query=branch%3Amain) to verify the current commit. A passing workflow is automated evidence only; it does not replace a hands-on Windows interaction pass or physical Android/OpenXR headset acceptance.

The captures are software-rendered CI evidence. **No physical Android/OpenXR headset session or target-device performance result is claimed.**
