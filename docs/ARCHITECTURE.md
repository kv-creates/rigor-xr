# Architecture

## Product rule

The user interface and the scientific engine are separate. Rendering must never own scientific truth; scene geometry must never be the only representation of a measurement. Model outputs arrive as dictionaries with explicit units and assumptions.

## Runtime layers

```text
Godot application root
  ├── Dashboard (mission atlas / mode selection)
  ├── Lab environment (3D room + cameras + stage)
  │     ├── Desktop orbit camera
  │     ├── XROrigin3D
  │     │     ├── XRCamera3D
  │     │     ├── left XRController3D
  │     │     └── right XRController3D
  │     └── Experiment HUD (same parameters and actions on both modes)
  └── Science adapter boundary
        └── Mission models (owned by science workstream)
```

The dashboard and experiment console are Control-based views. The lab stage is generated from primitive meshes to keep the repository importable without external assets. Replace or enrich those primitives only after the target headset frame budget is known.

## Data flow

1. `MissionCatalog` provides stable mission IDs and UI parameter metadata.
2. `ExperimentHUD` emits a mission ID, a dictionary of numeric parameter values, and a prediction payload.
3. `LabEnvironment` passes the payload to the optional science adapter.
4. The adapter returns a result dictionary. The HUD renders the summary and metrics without recalculating them.
5. Later capsule support should consume the same request/result payload, not a second UI-specific data format.

## Performance approach

- Prefer baked/static lighting and simple materials on standalone XR.
- Keep the mission apparatus low-poly and avoid costly post-processing in headset mode.
- Do not enable ray tracing, path tracing, volumetric fog, motion blur, depth of field, or screen-space reflections for the Android headset target.
- Profile on the actual target headset. Desktop visual quality and headset frame rate are separate acceptance gates.
- Keep scientific plots 2D and data-driven where possible; do not use dense 3D particle clouds as a substitute for quantitative output.

## Failure behaviour

- Missing OpenXR runtime: remain in desktop mode and display a clear notice.
- Missing science adapter: keep the lab navigable but explicitly report that the model is not connected.
- Invalid adapter response: display an integration error; never fabricate a result.
- Missing mission ID: reject the navigation request and remain on the atlas.
