# Architecture — campus-first RIGOR XR

## Product loop

Explore the campus → enter a specialist lab → use the instrument/evidence/calibration/replication stations → select a scenario → predict and lock → run the science model → inspect source evidence → hand off a blind capsule.

The 3D environment is the primary learning surface. The experiment HUD is an instrument panel and evidence companion, not the entire product.

## Application tree

    AppRoot
     ├─ WorldEnvironment / campus lighting
     ├─ RIGORResearchCampus
     │   ├─ main atrium and exploration directory
     │   ├─ specialist corridor
     │   └─ nine labelled room modules / door interaction areas
     ├─ DesktopResearcher (CharacterBody3D)
     │   ├─ collision capsule
     │   ├─ first-person camera
     │   └─ interaction RayCast3D
     ├─ PersistentXROrigin
     │   ├─ XRCamera3D
     │   ├─ left/right XRController3D
     │   │   ├─ world-space UI laser pointer
     │   │   └─ teleport/interact ray + right-hand snap turn
     │   └─ world-space HUD SubViewport panel
     ├─ DesktopOverlay
     │   ├─ campus field HUD
     │   └─ optional mission directory
     └─ Active LabEnvironment (when entered)
         ├─ LabRoomSetDressing
         ├─ ExperimentApparatus
         ├─ four interactive station objects
         ├─ ExperimentHUD
         │   ├─ scenario deck
         │   ├─ parameter controls and prediction lock
         │   ├─ compact evidence charts
         │   ├─ result/assumption notes
         │   └─ blind protocol import/export
         └─ ScienceAdapter

## Input separation

- Desktop uses a CharacterBody3D and camera. Right mouse captures look input; WASD/sprint/space move the researcher; E activates the nearest ray-targeted door/station.
- XR uses tracked OpenXR controllers. One ray/viewport bridge handles 2D HUD interaction. A second ray handles station/door activation and teleport-to-floor. The right primary thumbstick performs discrete snap turns.
- The active lab uses the desktop player's camera when on Windows, or the headset camera when in OpenXR mode. The mission controls do not create a second competing camera.

## Lab layout

Every lab has:
- discipline-specific apparatus under ExperimentApparatus;
- furniture/light/signage under LabRoomSetDressing;
- Instrument Console, Evidence Archive, Calibration Bay and Replication Vault interaction zones;
- the common ExperimentHUD as a compact overlay.

This separation is important for mixed reality: when passthrough is available, the virtual room shell can be hidden and the scientific apparatus retained. This current overlay is camera-relative; it is not world-anchored spatial mapping.

## Scenario and model flow

ScenarioLibrary supplies named parameter dictionaries for all nine missions. HUD applies one scenario, clears the old prediction and requires a fresh hypothesis lock. ScienceAdapter validates values again and returns the scientific output. The lab visualisation consumes returned model values; it does not create new scientific observations.

## XR / mixed-reality support

The app uses the native Godot OpenXR interface:
- persistent XROrigin/XRCamera;
- left/right controller trackers;
- a side-mounted world-space SubViewport panel;
- controller ray-to-viewport input mapping;
- teleportable campus floors and 30° snap turns;
- capability-checked passthrough via XRInterface.

The generic Android build does not include a specific Meta/Pico vendor extension. Passthrough may report unavailable until a device-specific plugin, extension and permission are configured. There is no claim of spatial anchors, scene reconstruction or real-world occlusion.

## Evidence boundary

Source observations, calculated models, schematic apparatus and blind capsules remain separate. The renderer cannot change model values. The campus, furniture and apparatus are procedural visual geometry and do not constitute scientific source data.
