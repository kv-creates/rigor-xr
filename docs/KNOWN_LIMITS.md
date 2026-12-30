# Known limits and acceptance plan

## What automated CI can prove

For the exact commit recorded by GitHub Actions, a green run can prove:
- Godot 4.8 project import and script registration;
- titration stoichiometry, pH, indicator, dilution and technique-fault unit tests;
- active-scene node/signal contract checks;
- a deterministic Mystery Bottle playthrough that interacts with the 3D world objects, obtains two concordant titres, restores power, diagnoses the transfer fault, sorts waste and exports the teacher report;
- a Station B playthrough that checks all coded separating-funnel mistakes and a correct lower/upper phase collection route;
- seven live screenshots captured from the running game;
- Windows x86_64 export and checksum verification;
- Android ARM64 generic OpenXR debug APK export and package/signature checks.

A green run does not prove physical PC performance, headset tracking quality, controller ergonomics, comfort, audio audibility or thermal behaviour on a specific device.

## Movement and physics boundaries

- The first-person controller is a capsule-based character with grounded acceleration/braking, slope handling, limited air control and subtle camera/hand follow-through.
- Designated glassware and bench instruments are rigid bodies with gravity and collision response. The grip interaction uses a damped spring, not a camera-parented freeze; the room shell and built-in benches remain static architecture.
- The current first-person hands are procedural glove meshes, not a full skeletal character with motion-captured locomotion, contextual animation blending or motion matching. This is not a reproduction of a AAA character-animation stack.
- The spring grip approximates hand constraint; it is not a deformable-object solver, fluid simulation or fully articulated finger-contact model.

## Scientific boundaries

- The simulation uses ideal 1:1 strong acid/strong base stoichiometry at a 25 °C reference condition.
- It does not model activity coefficients, full equilibrium speciation, temperature-dependent Kw, atmospheric CO₂ absorption, volumetric glass calibration certificates or real indicator absorbance.
- Phenolphthalein's pink threshold is simplified to pH 8.2.
- The simulated HCl concentrations and injected technique faults are authored educational test cases, not sourced laboratory observations.
- The 3D meniscus offset uses the live camera-to-meniscus viewing angle as a simplified parallax teaching model; it is not a complete optical simulation.
- Station B uses simplified reference densities, an authored settling interval and an idealised drain rate. It does not model emulsion formation, miscibility curves, temperature effects, flow turbulence or instrument tolerances.

## Product boundaries

- One mission is shipped: The Mystery Bottle.
- The first-person controller and Android OpenXR path share the same state and interaction targets.
- The repair robot runs locally and diagnoses from local action/state evidence; it has no network dependency.
- Teacher reports are written to the local device and contain technique evidence, not a learner identity or cloud roster.
- Sensory cues are optional substitutes and do not reproduce smell, heat or actual liquid resistance.

## Manual acceptance still required

- [ ] Windows: launch the exported EXE/PCK pair and complete the primary titration with mouse and keyboard.
- [ ] Windows: verify pause/accessibility settings and local CSV/HTML report files.
- [ ] Android OpenXR: install the exported APK on a supported headset and verify runtime entry.
- [ ] Headset: check controller trigger/grip mapping, teleport, stopcock manipulation, keypad selection and seated mode.
- [ ] Headset: assess readability, motion comfort, frame pacing, heat and battery use during the full transfer flow.
- [ ] Station B: confirm the real headset user can reach the stopper, vent control, receiver, stopcock and top-pour controls without unsafe reach or occlusion.
- [ ] Classroom: educator review of virtual PPE, waste sorting language, endpoint explanation, safe venting prompt and report usefulness.

Do not mark a manual item complete from a CI export or an untested code path.
