# Open data sources — active Chemistry build

## NIST Chemical Kinetics Database

The active model uses NIST Chemical Kinetics Database, Standard Reference Database 17, record 2008BEN/STR6120-6124:2.

- Reaction: CH₃CHO → CH₃· + HCO·.
- Source paper: Bentz, T.; Striebel, F.; Olzmann, M. (2008), “Shock-tube study of the thermal decomposition of CH₃CHO and CH₃CHO+H reaction,” The Journal of Physical Chemistry A, 112, 6120–6124.
- Experimental interval documented by the record: 1250–1650 K at 2.90 bar.
- Arrhenius parameters used by the educational fit: A = 2.8 × 10¹⁴ s⁻¹, Ea = 309049 J/mol.
- Gas constant used by RIGOR: R = 8.314462618 J mol⁻¹ K⁻¹.
- [NIST source record](https://kinetics.nist.gov/kinetics/Detail?id=2008BEN%2FSTR6120-6124%3A2)

The bundled CSV contains tabulated rate values calculated from the published Arrhenius fit. They are not independent raw detector measurements.

## Licence and scope

The NIST record is cited as the scientific source; the data note in data/experimental/chemistry/README.md documents the values and intended educational use. The model refuses values outside its fit interval. 1700 K appears only in the transfer question as an extrapolation-boundary reasoning task.

No other ten-world dataset is loaded by the active Chemistry experience. The pre-pivot archive is preserved separately under the legacy-ten-worlds Git tag.
