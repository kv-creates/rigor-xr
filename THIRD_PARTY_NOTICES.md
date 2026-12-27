# Third-party notices

## Godot Engine

RIGOR XR is built with the Godot Engine. Godot is available under the MIT License. Official project: https://godotengine.org/ . The Godot engine is not vendored in this repository; users install the official editor/export templates separately.

## Damped Pendulum Dataset

The included data/experimental/pendulum/len1_cond1_1.csv is from Enze Xu et al., “Damped Pendulum Dataset”: https://github.com/EnzeXu/Damped_Pendulum_Dataset . The upstream project is licensed under Apache License 2.0. The complete licence text is included at data/experimental/pendulum/LICENSE-APACHE-2.0.txt. Attribution, source and research citation are documented in the dataset README.

## OpenXR action map

The file openxr_action_map.tres is copied unchanged from GodotVR/godot-xr-tools tag 4.5.2, commit 6366586be10484c7affd21685a279d7d71b74437: https://github.com/GodotVR/godot-xr-tools . The upstream repository licenses its code under MIT; its root MIT licence applies to this action-map resource. The custom RIGOR controller pointer and viewport bridge are original RIGOR code.

## Original RIGOR assets

No external 3D model, image, font, sound, or texture packs are included in this version. The lab apparatus shapes are generated from Godot primitive meshes at runtime and labelled as schematic representations, not scans or experimental assets.

## Licence separation

The root MIT licence applies to original RIGOR source and documentation. It does not replace the Apache-2.0 licence on the third-party dataset. Preserve each source's notices when redistributing.
