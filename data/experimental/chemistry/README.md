# NIST acetaldehyde decomposition kinetics

## Primary source

NIST Chemical Kinetics Database, Standard Reference Database 17, record **2008BEN/STR6120-6124:2**.

- Reaction: CH₃CHO → CH₃· + HCO·
- Source paper: Bentz, T.; Striebel, F.; Olzmann, M. (2008), “Shock-tube study of the thermal decomposition of CH₃CHO and CH₃CHO+H reaction,” *The Journal of Physical Chemistry A*, 112, 6120–6124.
- Exact NIST record: https://kinetics.nist.gov/kinetics/Detail?id=2008BEN%2FSTR6120-6124%3A2
- NIST classifies this record as an experimental absolute rate value measured directly using a shock tube.
- Reaction order: first order; temperature 1250–1650 K; pressure 2.90 bar.

## Reported expression

k(T) = A exp(−Ea / RT)

- A = 2.8 × 10¹⁴ s⁻¹
- Ea = 309,049 J/mol
- R = 8.314472 J mol⁻¹ K⁻¹ (NIST database value; RIGOR uses 8.314462618 J mol⁻¹ K⁻¹ for its calculation).

## Included table semantics

The CSV contains the 17 rate-constant values shown on this exact NIST record. NIST explicitly labels the table as **rate constant values calculated from the Arrhenius expression**. They are calculated tabulations from the experiment-derived fit, not independent raw detector readings. RIGOR keeps the fitted curve and the tabulated values in separate labelled plot panels.

The adjacent NIST records :1 and :3 describe different pressures and different Arrhenius parameters. RIGOR does not use their values in this mission.

NIST has its own database terms. This project includes only the small cited reaction-record table needed for the learning visualisation and does not mirror the full NIST database.
