# Build and evidence pipeline

RIGOR XR's repository pipeline is designed to produce three independently reviewable outputs from the same source revision: automated validation, desktop/mobile exports and repeatable visual evidence.

## Workflow

```mermaid
flowchart TD
    A["Commit / pull request"] --> B["Checkout source"]
    B --> C["Godot 4.8.0 import"]
    C --> D["Headless smoke & regression tests"]
    D --> E["Windows x86_64 export"]
    D --> F["Android ARM64 OpenXR debug export"]
    D --> G["Xvfb software-rendered desktop capture"]
    E --> H["Checksums + downloadable artifact"]
    F --> I["APK signature / payload checks + artifact"]
    G --> J["Screenshot artifact"]
    J --> K["On successful main build: publish docs/screenshots"]
```

## Build outputs

| Output | Job | Verification |
|---|---|---|
| Windows desktop | `windows-desktop-export` | Executable exists; SHA-256 manifest generated |
| Android OpenXR | `android-openxr-debug-export` | APK signature, application ID, ARM64 native payload and action map checked |
| App screenshots | `application-screenshot-capture` | Dashboard, hub, directory and four learning worlds captured at 1440 × 900 |

## Screenshot evidence

Screenshots are captured in a software-rendered desktop session using Xvfb and Godot's Compatibility renderer. Successful main-branch runs publish the images to `docs/screenshots/`, where the README embeds them.

These images prove what the automated desktop scene rendered at capture time. They are not headset captures and do not prove controller comfort, passthrough, physical tracking or headset frame rate.

## Artifact retention

Build zips and the raw screenshot bundle are GitHub Actions artifacts and expire according to repository retention settings. The README screenshot gallery is committed to the repository so the visual project overview is not dependent on a temporary artifact download.
