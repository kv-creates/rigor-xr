# Architecture

## Product rule

The scientific engine owns numeric truth. Rendering displays results but never calculates them. The measured pendulum dataset is stored separately from calculated model series. All model outputs include units and assumptions.

## Runtime

    Godot AppRoot
     ├─ Persistent OpenXR origin / camera / left and right controllers\n │   ├─ XR Tools controller laser pointers\n │   └─ XR Tools world-space SubViewport panel
     ├─ Dashboard / mission atlas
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
             ├─ reaction-coordinate profile
             └─ diffusion (Fourier series)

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
