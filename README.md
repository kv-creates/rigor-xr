# RIGOR XR
**Scientific Discovery & Reproducibility Lab**

[![Validation and builds](https://github.com/kv-creates/rigor-xr/actions/workflows/validate.yml/badge.svg)](https://github.com/kv-creates/rigor-xr/actions/workflows/validate.yml)

RIGOR is a local-first science learning environment for Windows desktop and Android OpenXR headsets. Its core loop is:

**Predict → Experiment → Interrogate evidence → Export blind protocol → Independently replicate.**

The same scientific models run offline on both targets. There is no account, cloud service, remote AI, or network dependency in the experiment workflow.

## Four missions

| Discipline | Mission | Scientific basis and evidence |
|---|---|---|
| Physics | Finite-amplitude pendulum | Elliptic-integral period and RK4 trajectory, alongside an unchanged 6,000-row PASCO sensor trace from an openly licensed university-lab dataset. |
| Engineering | Simply supported beam | Euler–Bernoulli solution for a prismatic beam under a central point load. A bounded, transparent analytical model; not a structural safety tool. |
| Chemistry | Measured gas-phase reaction kinetics | NIST-recorded Arrhenius expression for O₂ + H → OH + O from a shock-tube study. NIST tabulated markers are calculated from the same fit, not independent raw sensor readings. |
| Biology | One-dimensional diffusion | Fourier-series solution of Fick's second law with no-flux boundaries, using molecular/tissue-scale parameter ranges. A deterministic continuum model, not measured cell data. |

### Evidence integrity

- No fabricated sensor trace is presented as a measurement.
- The pendulum CSV is bundled unchanged with its source attribution and Apache-2.0 licence.
- Chemistry uses a cited NIST record and labels its tabulated values as fit-derived.
- Beam and diffusion outputs are calculated from explicit equations and are labelled as model results.
- The 3D apparatus meshes are schematic visual aids, not scans or experimental evidence. They are labelled as schematic / not to scale.

## Product features

- Desktop dashboard and four-mission atlas.
- Mission-specific 3D schematic apparatus.
- Experiment controls with parameter validation, prediction lock, units, assumptions, and plotted output.
- Separate panels for calculated curves and sourced reference data.
- Blind protocol capsules: JSON export/import carries mission and parameters but omits the original prediction and result.
- Native OpenXR origin, camera, tracked left/right controllers, world-space UI panel, laser raycasting, and trigger-to-UI input bridge.
- Local-first operation; capsules are stored under the app's user data directory.
- Godot 4.8 project, Windows and Android export presets, and automated CI builds.

## Run from source

1. Install **Godot 4.8.0 Standard**.
2. Clone this repository:

       git clone https://github.com/kv-creates/rigor-xr.git
3. Import project.godot in Godot.
4. Press F5.

The desktop build does not require an OpenXR runtime. Headset mode is activated from the dashboard when a compatible OpenXR runtime is available.

## Build artifacts

GitHub Actions runs validation first, then exports:

- **Windows x86_64** executable and PCK.
- **Android ARM64 generic OpenXR** debug APK.

Open the [latest successful workflow run](https://github.com/kv-creates/rigor-xr/actions) and download the artifacts from its Artifacts section. The Android APK is a generic OpenXR build; it is not a vendor-specific store release. The APK signature, package ID, ARM64 runtime library, and bundled OpenXR action map are checked in CI. Both platform artifacts include SHA-256 checksums.

**Hardware limitation:** CI can build and inspect the APK, but it cannot verify headset launch, controller tracking, UI comfort, thermal behaviour, or frame rate on a physical headset. Those checks are documented in docs/QA_RELEASE.md and remain required before calling this a device-certified release.

## Automated validation

Run locally:

    godot --headless --xr-mode off --editor --path . --quit
    godot --headless --xr-mode off --path . --script res://tests/run_tests.gd

The smoke suite checks:
- Mission catalogue and parameter metadata.
- Pendulum, beam, NIST reaction-kinetics, and diffusion calculations against reference values.
- The real 6,000-row pendulum CSV and peak-marker count.
- Invalid and non-finite input rejection.
- Blind capsule schema, privacy rules, and JSON save/load round-trip.
- Application boot, XR rig and controller pointer construction, world-space UI viewport, mission entry, HUD/result rendering, capsule picker ownership, and return navigation.

## Documentation

- [Architecture](docs/ARCHITECTURE.md)
- [Scientific models and validation](docs/SCIENTIFIC_MODELS.md)
- [Open scientific data sources and licences](docs/OPEN_DATA_SOURCES.md)
- [Pendulum dataset provenance](data/experimental/pendulum/README.md)
- [Experiment capsule schema](docs/EXPERIMENT_CAPSULES.md)
- [Windows and Android OpenXR build guide](docs/BUILD_WINDOWS_ANDROID.md)
- [QA and release gates](docs/QA_RELEASE.md)
- [Integration contract](docs/TEAM_INTEGRATION.md)
- [Third-party notices](THIRD_PARTY_NOTICES.md)

## Licensing

Original RIGOR source code and documentation are MIT licensed. The bundled pendulum CSV retains its upstream Apache-2.0 licence and attribution. The NIST chemistry record is cited and not mirrored as a bulk database extract. See THIRD_PARTY_NOTICES.md before redistributing.


The headset UI panel is side-mounted so the 3D apparatus remains visible in the user's forward view; its dimensions and placement are covered by the automated scene test.
