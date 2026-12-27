# Real cantilever-beam vibration reference data

## Source and attribution
- Dataset: Vibration data for cantilever beam
- Author/maintainer: Austin Downey and ARTS Laboratory contributors
- Original repository: https://github.com/ARTS-Laboratory/dataset-free-vibration-of-cantilever-beam
- Original file: Vibration_measurement.txt (1,177,599 measured samples)
- Licence: Creative Commons Attribution-ShareAlike 4.0 International (CC BY-SA 4.0); full text is included in LICENSE-CC-BY-SA-4.0.txt.

## Included reference file
The included CSV retains every 40th timestamped acceleration sample from the original measurement (29,440 samples; effective 640 Hz). No values are invented, interpolated, smoothed, filtered, or offset. Original retained time and acceleration values are preserved.

The source repository's analysis script produces frequency/spectrogram plots through 150 Hz. The RIGOR plot displays every second row of the reduced CSV, retaining a 320 Hz effective sample rate (160 Hz Nyquist), and keeps the complete reduced CSV available in the repository.

## Interpretation boundary
This is a **cantilever** free-vibration measurement, not the same boundary condition or loading case as RIGOR's simply supported static central-load beam equation. RIGOR displays it only as a separate real reference trace. It is not used to fit or validate the static deflection model.

The plotted source dataset is acceleration (m/s²) against time (s), not a beam deflection curve.

## Integrity and transformation
- Original source points: 1,177,599
- Reduced CSV points: 29,440
- Original interval: 0.0000390625 s
- Reduced interval: 0.0015625 s
- The CSV is a uniform 40:1 row selection and is an adaptation distributed under the same CC BY-SA 4.0 terms.
