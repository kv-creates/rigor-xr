# Build and evidence pipeline

The validation workflow runs on pull requests to main, main pushes and manual dispatch.

~~~mermaid
flowchart TD
  A[Commit or PR] --> B[Godot 4.8 resource import]
  B --> C[Titration science and scene tests]
  C --> D[Full Mystery Bottle playthrough]
  D --> E[Live gameplay screenshot capture]
  E --> F[Windows x86_64 export]
  E --> G[Android ARM64 OpenXR APK export]
  F --> H[Checksums and package artifact]
  G --> I[APK signature and payload checks]
  E --> J[Five screenshot files and test logs]
  J --> K[Main branch runtime gallery update]
~~~

## Validation

- Godot 4.8 import and titration science/scene contract tests.
- End-to-end gameplay through world-object interactions: PPE, burette preparation, meniscus readings, pipetting, indicator, endpoint, concordant titres, keypad, power restoration, transfer fault diagnosis, waste sorting, cleaning and teacher report.
- Five real screenshots captured from the running main scene, not generated from Blender.
- Windows x86_64 export, executable/PCK checksum.
- Android ARM64 OpenXR debug APK, package signature, native ARM64 library and OpenXR action map verification.

## Runtime images

The capture script sets a 1600 × 900 viewport and captures:
- Mystery Bottle room and apparatus;
- burette preparation and the cleared tip;
- prepared HCl aliquot and indicator;
- pale-pink endpoint;
- restored laboratory power.

PR runs upload images and logs as artifacts but do not commit them. A successful main run uploads the five runtime screenshots and commits them to docs/screenshots/gameplay with CI bot identity. The generated documentation commit uses a skip-CI suffix to prevent a recursive workflow loop.

## Artifact and device boundary

Windows and Android downloads are build artifacts for the exact checked commit. A green export verifies packaging only. It does not prove physical headset tracking, ergonomics, thermal stability, frame rate or compatibility with every Windows PC. Those checks remain manual; see docs/KNOWN_LIMITS.md.
