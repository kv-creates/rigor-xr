# OpenFlume measured PIV velocity profiles

## Source and attribution

- Project: OpenFlume, Brown University Harris Lab.
- Repository: https://github.com/harrislab-brown/OpenFlume
- Source directory: Experimental Validation/piv speed sweep/
- Source files: 09_gate_data.csv, 13_gate_data.csv, 17_gate_data.csv, 22_gate_data.csv, 27_gate_data.csv, 33_gate_data.csv, 40_gate_data.csv.
- Licence: Creative Commons Attribution-ShareAlike 4.0 International (CC BY-SA 4.0); complete licence text included as LICENSE-CC-BY-SA-4.0.txt.
- The project describes a 5 × 5 cm laboratory flume, characterised using particle image velocimetry (PIV), with free-stream speeds up to 50 cm/s.

## Included table

Seven original PIV profiles are concatenated with their source condition code and sample order:
- condition codes: 09, 13, 17, 22, 27, 33 and 40.
- recorded variables: mean horizontal velocity (cm/s) and standard deviation (cm/s).
- no values are generated, smoothed, filtered or interpolated.
- the added profile sample index is a row ordinal only. It is not a physical coordinate in millimetres and must not be labelled as such unless the source's coordinate definition is established separately.

The CSV is a lossless row-wise concatenation of the seven source files; only the column names and two identifying columns (source condition code and row ordinal) have been added. It is distributed under the same CC BY-SA 4.0 terms as the source.

## RIGOR use

RIGOR's open-channel hydraulics mission displays the measured PIV velocity and reported standard deviation for the selected source condition. The result panel explicitly identifies the source data as PIV measurements and retains the condition code. No synthetic velocity profile or CFD output is generated or presented.

## Limitations

The profile samples are indexed in source row order because the original CSV contains velocity values and standard deviations but no explicit coordinate column. Do not interpret the row index as depth, distance from the wall, or physical measurement coordinate. This data-exploration task is about recorded measured velocity variation and reported spread, not a reconstructed spatial CFD solution.
