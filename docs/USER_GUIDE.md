# Player quick start — Chemistry Wing

RIGOR: Afterhours opens directly into one walkable, first-person Chemistry laboratory. A dark research wing has to be restored through a short reaction-kinetics investigation.

## First launch

The field brief appears on first launch. Read the safety instruction and controls, then choose Begin Experiment. Use Esc on desktop or the right-controller menu button in OpenXR to pause and open settings.

## Desktop controls

| Input | Action |
|---|---|
| W / A / S / D | Walk |
| Mouse movement | Look around |
| E or left click | Interact with a physical control or station |
| F | Grab or release the highlighted physics beaker |
| N + mouse movement | Tilt the held beaker to pour |
| Q | Show the wafting cue for the sample |
| R | Run the model after making a prediction |
| Esc | Pause, settings, resume |

## The investigation

1. Read the sealed shock-tube apparatus and the physical RISE / FALL / SAME pad.
2. Choose a prediction using one of the three bench switches. The model remains gated until the prediction is recorded.
3. Change the reaction temperature within 1250–1650 K, then press the physical Run control or R.
4. Observe the rate result and compare the evidence.
5. The separate preparation beaker can be grabbed, tilted and poured. It is a handling exercise, not the shock-tube reaction vessel.
6. Press Q near the sample or use the XR trigger while aiming at it to see the wafting cue. Waft from a distance; never sniff unknown vapour directly.
7. Complete three explanation prompts and the 1700 K transfer case.
8. Mastery saves evidence locally and restores the Chemistry power relay.

The 1700 K case lies outside the validated fit interval. It is intentionally a transfer question; the model does not accept 1700 K as a validated run.

## XR controls

The generic Android OpenXR build uses head tracking, controller pointer/trigger interactions and grip to grab/release the beaker. Teleport uses the controller's aim surface when it is not targeting an interactable. The right-controller menu button opens pause/settings.

Actual controller mapping and comfort vary by headset runtime. Complete the physical-device checks in KNOWN_LIMITS.md.

## Settings and reports

The system menu includes captions, seated/lower-camera mode, virtual hand-motion lag, and music/SFX/ambience levels. Progress and settings are stored locally.

Choose Export Teacher Report from the menu to create timestamped CSV and HTML summaries under the app's user data folder. No learner account or cloud sync is required.
