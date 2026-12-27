# RIGOR XR — learner quick-start

This guide explains exactly what to click and what the result means.

## A. Start on Windows

1. Download the RIGOR-XR-Windows-x86_64 artifact from the latest successful GitHub Actions run.
2. Extract the ZIP into a normal folder.
3. Keep RIGOR-XR.exe and RIGOR-XR.pck in the same folder.
4. Double-click RIGOR-XR.exe.
5. The dashboard opens. You do not need an account or an internet connection to run a mission.

## B. Start on an Android OpenXR headset

1. Download and unzip RIGOR-XR-Android-OpenXR-ARM64-debug.
2. Turn on developer mode and USB debugging on the headset.
3. Connect the headset to a computer with Android platform tools installed.
4. Run: adb install -r RIGOR-XR.apk
5. Put on the headset and launch RIGOR XR from the app library.
6. Select Enter headset mode.
7. Aim a controller laser at the panel and press the trigger to activate the interface.

The APK is generic Android ARM64 OpenXR debug output. Test it on the actual headset before using it in a live demonstration. A successful CI export alone does not guarantee every headset runtime.

## C. Run an experiment

1. Search the mission library or select a discipline filter.
2. Open a mission card. Read its evidence tag and source name before entering the lab.
3. Adjust sliders or the dropdown source selector. The units appear next to each input.
4. Write a prediction in the prediction field. Make it a specific statement, for example: “Increasing the initial angle will make the period longer than the small-angle estimate.”
5. Press Lock prediction. The experiment cannot run until this step is completed.
6. Press Run experiment.
7. Read the result summary and key measurements.
8. Inspect the calculated panel and the separate source/reference panel. Source values are not blended into model output.
9. Expand/read the model and evidence notes to understand the assumptions and limitations.

## D. What do the charts mean?

- A curve labelled **calculated/model** is computed from an equation in the ScienceAdapter.
- A curve or marker labelled **measured/source** comes from the cited source file or table.
- Error bars on the diffusion and PIV panels show the source-reported standard deviation/uncertainty. They are not silently converted into confidence intervals.
- The Earthquake globe markers are sampled catalogue event locations; each point corresponds to an actual catalogue row.
- The NOAA climate chart compares two different NOAA products: the Mauna Loa station record and the global marine-surface monthly average.
- The OpenFlume horizontal axis is source sample order because the source files do not include a physical coordinate. Do not interpret it as channel depth.

## E. Run a blind replication

1. On the original experiment, press Export blind protocol.
2. A JSON file is saved locally in the app's user data directory.
3. Give that JSON file to a second learner.
4. The second learner opens the same mission and presses Import protocol.
5. The second learner makes and locks their own prediction before running.
6. Compare the second result with the original record independently. The capsule itself does not expose the original prediction or result.

## F. Astronomy — confirmed exoplanet catalogue

1. Open **The confirmed exoplanet population**.
2. Set the earliest discovery year to focus the archive on a particular era.
3. Choose a discovery method: all methods, transit, radial velocity, microlensing, direct imaging, transit-timing variations, eclipse-timing variations or other methods.
4. Adjust maximum planet radius and orbital period.
5. Press Run. Read the number of complete matching archive rows and the median radius/orbital period. Inspect the scatter plot and the annual discovery-count aggregation.
6. Inspect the 3D atlas for representative planet records selected from the filtered rows.

This is a fixed NASA Exoplanet Archive snapshot downloaded on 3 November 2026, not a live feed. PSCompPars is a composite population table: parameters for one planet can come from different published sources. The 3D catalogue index is not a to-scale orbital simulation.

## G. Electrochemistry — battery OCV relaxation

1. Open **Battery chemistry & 24-hour OCV relaxation**.
2. Select one of the eight source cells. Each option identifies the battery and chemistry.
3. Choose charge or discharge conditioning.
4. Choose one of the source-recorded SOC levels.
5. Press Run. Read the initial, 1-hour, 6-hour and 24-hour OCV values and the total measured relaxation change.
6. Where the same cell and SOC were measured under the opposite conditioning, compare that source trace in the separate reference panel.

Not every battery was measured at every SOC. When a selected combination is absent from the original CSV, the app rejects it instead of filling the gap. These are open-circuit-voltage measurements after the source/load was disconnected; they are not loaded discharge curves and are not an SOC, SOH, remaining-useful-life or safety estimator.

## H. What the application does not claim

- It does not predict earthquakes.
- It does not produce future climate forecasts.
- It does not estimate real structural safety or design-code compliance.
- It does not claim that the cantilever vibration trace validates the simply-supported static beam formula.
- It does not claim that a modelled diffusion profile is a biological cell measurement.
- It does not invent missing source coordinates or fill missing measurements with zero.
- It does not present the NASA catalogue as a live feed, a self-consistent physical solution for every planet, or an orbital-mechanics simulation.
- It does not estimate battery SOC, SOH, remaining useful life or cell safety from OCV relaxation.
