# Build and evidence pipeline

The validate workflow runs on pull requests, main pushes and manual dispatch.

~~~mermaid
flowchart TD
  A[Commit or PR] --> B[Godot 4.8 resource import]
  B --> C[Chemistry unit and scene tests]
  C --> D[Full end-to-end playthrough]
  D --> E[Live gameplay screenshot capture]
  E --> F[Windows x86_64 export]
  E --> G[Android ARM64 OpenXR APK export]
  F --> H[Checksums and package artifact]
  G --> I[APK signing and payload checks]
  E --> J[Five screenshot files and test logs]
  J --> K[Main branch runtime gallery update]
~~~

## Validation

- Godot 4.8 import and Chemistry unit/scene tests.
- End-to-end gameplay through prediction, run, misconception hint, explanation, 1700 K transfer, local persistence, power relay, teacher report, settings, pause and restart.
- Five real screenshots captured from the running main scene, not generated from Blender.
- Windows x86_64 export, executable/PCK checksum.
- Android ARM64 OpenXR debug APK, package signature, application ID, native ARM64 library and OpenXR action map verification.

## Runtime images

The capture script sets a 1600 × 900 viewport and saves:
- field brief,
- prediction and lab bench,
- reaction evidence,
- 1700 K transfer,
- power restored.

PR runs upload images and logs as artifacts but do not commit them. A successful main run uploads the five runtime screenshots and commits them to docs/screenshots/gameplay with CI bot identity. The generated documentation commit uses a skip-CI suffix to prevent a recursive workflow loop.

## Artifact and device boundary

Windows and Android downloads are build artifacts for the exact checked commit. A green export verifies packaging only. It does not prove physical headset tracking, ergonomics, thermal stability, frame rate or compatibility with every Windows PC. Those checks remain manual; see KNOWN_LIMITS.md.
