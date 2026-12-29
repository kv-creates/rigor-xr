# Build and evidence pipeline

RIGOR XR's pipeline produces reproducible validation, platform exports and visual evidence from the same source revision.

## Workflow

~~~mermaid
flowchart TD
    A["Commit / pull request"] --> B["Godot 4.8.0 import"]
    B --> C["Headless smoke and regression tests"]
    C --> D["Windows x86_64 export"]
    C --> E["Android ARM64 OpenXR debug export"]
    C --> F["Godot software-rendered captures"]
    F --> G["Dashboard + campus + ten world screenshots"]
    F --> H["Three furnished Chemistry camera views"]
    D --> I["Checksums + build artifact"]
    E --> J["APK signature and payload checks + artifact"]
    G --> K["Screenshot artifact"]
    H --> L["Chemistry camera artifact"]
    K --> M["Main-only gallery publish after all jobs pass"]
    L --> M
    M --> N["docs/screenshots/"]
~~~

## Validation jobs

| Job | Output | Verification |
|---|---|---|
| **godot-smoke-tests** | Headless project checks | Godot 4.8.0 import, startup, science/model regressions, ten-world catalogue, interaction and assessment tests |
| **windows-desktop-export** | Windows x86_64 package | Executable and PCK presence, SHA-256 manifest |
| **android-openxr-debug-export** | Generic Android ARM64 OpenXR APK | APK signature, package ID, ARM64 native payload and OpenXR action map |
| **application-screenshot-capture** | 12 application screenshots + 3 Chemistry room views | Xvfb software rendering with Godot Compatibility renderer |
| **reaction-kinetics-stage1-capture** | Room shell capture and furnished-room manifest | Isolated scene runtime capture and manifest thresholds |
| **publish-visual-evidence** | Committed screenshot gallery | Runs only on main after all five validation/export/capture jobs pass |

## Screenshot evidence

The application pack contains:
- Dashboard and research campus views.
- Ten first-person science-world captures at 1440 × 900.
- Three furnished Chemistry Wing fixed-camera views at 1600 × 1000: entry-wide, hero bench and opposite corner.

All images are captured from running Godot scenes using Xvfb and the Compatibility renderer. On a successful main-branch run, the publisher verifies all 15 files and commits the set into docs/screenshots/ so the README gallery remains visible without downloading a temporary artifact.

Pull-request builds do not push generated images. Their original screenshots remain available as run artifacts for review. A failed or partial run never updates the committed gallery.

## Artifact retention and evidence limits

Windows, Android, GLB/manifest and original screenshot bundles are uploaded as GitHub Actions artifacts and expire according to repository retention settings. The committed screenshot gallery persists in Git and is refreshed only after a fully successful main-branch run. When the publisher has to commit changed images, it dispatches one additional validation run against that new main commit. That second run validates the exact screenshot-bearing head and does not publish again, so the process cannot loop.

The images show software-rendered desktop output. They are not headset photographs and do not prove physical tracking, passthrough, controller comfort, device compatibility, sustained frame rate or thermal behaviour.
