# Architecture

## Product rule

The scientific engine owns numeric truth. Rendering displays results but never calculates them. The measured pendulum dataset is stored separately from calculated model series. All model outputs include units and assumptions.

## Runtime

    Godot AppRoot
     ├─ Persistent OpenXR origin / camera / left and right controllers
     │   ├─ Native XRController3D ray pointers and trigger input
     │   └─ World-space SubViewport panel with mouse input bridge
     ├─ Desktop CanvasLayer dashboard
     └─ Lab environment
         ├─ discipline-specific schematic apparatus
         ├─ desktop orbit camera
         ├─ experiment HUD
         │   ├─ parameter controls
         │   ├─ locked prediction
         │   ├─ result summary and plot
         │   └─ blind protocol import/export
         └─ ScienceAdapter
             ├─ pendulum (elliptic integral + RK4)
             ├─ beam (Euler–Bernoulli)
             ├─ NIST Arrhenius reaction-kinetics fit
             └─ diffusion (Fourier series)

## Desktop and XR UI

The dashboard and experiment console are Control-based views. In desktop mode, the active view is a child of a CanvasLayer. In headset mode, the same Control is reparented into a SubViewport displayed on a world-space quad. Each XRController3D has a ray pointer. The pointer raycasts against the panel's collision body, maps the 3D hit point to SubViewport coordinates, and injects mouse motion/button events. Trigger click is mapped to the OpenXR action named trigger_click.

The world-space panel and controller pointer use native Godot/OpenXR nodes; no external XR interaction plugin is required. The included OpenXR action map is attributed in THIRD_PARTY_NOTICES.md.

## Science API

RigorScienceAdapter.run_experiment(mission_id, parameters, prediction) returns a dictionary with status, summary, metrics, assumptions, model_version, and plotted series. The adapter validates every required parameter and rejects unknown mission IDs, non-finite values, and values outside the mission's validated educational bounds.

## Experimental data

The real pendulum sensor CSV is bundled under data/experimental/pendulum/ with a separate licence and provenance record. It is parsed into a reference plot series and never combined with model output in the same series. The other mission outputs are equation-based teaching models and are not presented as real measurements.

## Capsules

RigorCapsuleManager creates and validates schema-versioned blind protocol JSON. It does not serialize prediction or outcome. Import is data-only; no executable scripts are accepted. Science adapter validates the imported parameter values again.

## Performance

- Use baked/static lighting and low-cost materials on standalone XR.
- Avoid expensive post-processing in headset mode.
- Keep data plots 2D and numerical.
- Do not assume desktop frame rate implies headset performance.
- Renderer choice is a target-device test.
