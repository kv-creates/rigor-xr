# RIGOR XR

**The Scientific Discovery & Reproducibility Lab** — a local-first XR learning environment where learners make a prediction, run an experiment, examine where a model breaks, and hand a reproducible protocol to another learner.

> **Repository status (27 December 2026):** this is the XR/product foundation. The Godot application shell, mission catalogue, desktop lab environment, experiment console, persistent OpenXR rig, integration contract, and automated smoke tests are being established here. The scientific computation adapter is a separate integration owned by the science workstream. A Windows installer or Android APK is **not** claimed to exist yet.

## What makes RIGOR different

Most virtual labs stop at visualising a concept. RIGOR is designed around a complete scientific learning loop:

1. **Predict** — record an expectation before the experiment.
2. **Experiment** — change documented parameters and run a deterministic model.
3. **Interrogate** — inspect evidence and the difference between prediction and model output.
4. **Replicate** — export an experiment capsule and let another learner repeat the protocol without seeing the original result.
5. **Compare** — review whether the independent replication agrees within declared tolerances.

The product shell is deliberately separate from scientific models. The same mission identity, parameter payload, prediction, and result contract can be used by desktop and headset interfaces.

## Mission atlas

| Mission | Discipline | Learning focus |
|---|---|---|
| Pendulum: where the approximation bends | Physics | Compare the small-angle approximation with finite-amplitude behaviour. |
| Beam: stiffness under load | Engineering | Explore span, stiffness, load, and deflection under stated beam assumptions. |
| Reaction landscape | Chemistry | Read activation barriers and reaction enthalpy from an energy profile. |
| Diffusion: the moving gradient | Biology | Explore how diffusivity, domain length, and elapsed time affect a bounded concentration profile. |

These are bounded educational models, not professional engineering, clinical, or laboratory safety tools.

## Current project structure

```text
.
├── .github/workflows/validate.yml
├── docs/
│   ├── ARCHITECTURE.md
│   ├── BUILD_WINDOWS_ANDROID.md
│   └── TEAM_INTEGRATION.md
├── scenes/
│   ├── app_root.tscn
│   └── lab/lab_environment.tscn
├── scripts/
│   ├── app/app_root.gd
│   ├── catalog/
│   ├── lab/
│   ├── ui/
│   └── xr/
├── tests/run_tests.gd
└── project.godot
```

## Run the desktop shell

1. Install **Godot 4.8.0 Standard** and matching export templates.
2. Import this repository in Godot using **Import** and select `project.godot`.
3. Press **F5** or use **Run Project**.
4. Choose a mission from the atlas. The lab is generated from primitive meshes, so the initial project does not depend on downloaded models or textures.
5. Drag with the left mouse button to orbit the desktop camera; use the wheel to zoom.

The mission console builds parameter controls from the mission catalogue. Until the science adapter is integrated, the run action reports that the model module is not connected rather than fabricating scientific output.

## OpenXR

OpenXR is enabled in project settings at startup because the Vulkan backend requires early OpenXR setup. The app does not switch the main viewport to headset output until the learner selects **Headset mode**. On machines without a usable runtime, the app should remain usable in desktop mode and show a clear message.

- Use a compatible OpenXR runtime and the vendor support required by the target headset.
- For Android, configure the Android SDK/JDK and the matching Android export preset. Godot 4.6+ can export to many Android OpenXR devices without the vendor plugin, but the vendor plugin remains recommended for device-specific extensions and store releases.
- The lab has a persistent XR origin, tracked camera, and left/right controller nodes.
- Controller-driven UI interaction and locomotion are not yet release-complete; the current headset foundation validates session/camera/controller structure only.

See [the build and export guide](docs/BUILD_WINDOWS_ANDROID.md). A successful desktop import is not evidence of Android/OpenXR compatibility. The exported build must be tested on the actual headset.

## Team boundary

The XR/product workstream owns `scripts/app/`, `scripts/ui/`, `scripts/lab/`, `scripts/xr/`, `scripts/catalog/`, and the product/build documentation.

The science workstream should implement the adapter in `scripts/science/science_adapter.gd` and its model/tests in `scripts/science/`. It should not need to edit the dashboard, lab scene, or XR rig. The exact method contract is documented in [TEAM_INTEGRATION.md](docs/TEAM_INTEGRATION.md).

## Validation

The repository includes a dependency-free Godot smoke-test runner:

```bash
godot --headless --xr-mode off --editor --path . --quit
godot --headless --xr-mode off --path . --script res://tests/run_tests.gd
```

GitHub Actions runs the same checks on pushes and pull requests. A local engine test and a headset export/on-device test are separate release gates.

## Privacy and safety

- No sign-in, analytics, cloud service, or remote model is required by the product shell.
- The current shell does not capture camera or microphone data.
- Keep experiment capsules free of personal information.
- Display model assumptions, units, and limitations alongside results.
- Do not present the educational beam model as a structural safety assessment or the chemistry profile as quantum-chemistry output.

## Licensing

The repository source is released under the MIT License. Any third-party assets added later must retain their own licence and attribution requirements.
