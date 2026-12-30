# Scientific model — Chemistry Wing

## Active model

Only one scientific mission is exposed in the current build: first-order acetaldehyde decomposition using a source-bounded Arrhenius fit.

[
k(T) = A e^{-E_a/(RT)}
]

- Reaction: CH₃CHO → CH₃· + HCO·.
- Source: NIST Chemical Kinetics Database, SRD 17, record 2008BEN/STR6120-6124:2.
- Paper: Bentz, T.; Striebel, F.; Olzmann, M. (2008), *The Journal of Physical Chemistry A*, 112, 6120–6124.
- Source interval: 1250–1650 K at 2.90 bar.
- (A = 2.8 	imes 10^{14};s^{-1}).
- (E_a = 309049;J,mol^{-1}).
- (R = 8.314462618;J,mol^{-1},K^{-1}).
- The bundled 17-point reference series contains values NIST labels as calculated from the Arrhenius expression; they are not independent raw detector readings.

Source record: [NIST 2008BEN/STR6120-6124:2](https://kinetics.nist.gov/kinetics/Detail?id=2008BEN%2FSTR6120-6124%3A2).

## Model use in the game

The player changes temperature only within 1250–1650 K. The science adapter rejects values outside that fit range. The 1700 K Field Check question is not passed to the model; it tests whether the learner recognises extrapolation beyond the evidence.

## Limits

This is an educational fit, not a validated universal reaction solver, process-control tool or chemical safety assessment. The 3D shock tube is a schematic visualisation and does not represent a live experiment. See [Open Data Sources](OPEN_DATA_SOURCES.md) and [Known Limits](KNOWN_LIMITS.md).
