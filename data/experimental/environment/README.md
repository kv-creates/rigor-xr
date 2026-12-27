# NOAA atmospheric CO₂ monthly observations

## Source and citation

- Provider: NOAA Global Monitoring Laboratory (GML), Carbon Cycle Greenhouse Gases group.
- Source CSV mirror: https://github.com/datasets/co2-ppm (files sourced from NOAA GML).
- Primary source: https://gml.noaa.gov/ccgg/trends/
- ERDDAP dataset: NOAA GML monthly mean CO₂; Mauna Loa dataset ID greenhouse_gases_co2_trends_monthly_mlo.
- Licence: NOAA GML identifies these U.S. Government measurements as CC0 1.0 public-domain data; citation to NOAA GML and contributing agencies is requested.
- Source snapshot checked: 27 December 2026.

## Included source files

- noaa_mlo_monthly_co2.csv: monthly mean CO₂ at Mauna Loa Observatory (MLO), with NOAA trend and ancillary measurement metadata. Snapshot rows span March 1958 through November 2026.
- noaa_global_monthly_co2.csv: global marine-surface monthly mean CO₂ with reported uncertainty columns. Snapshot rows span January 1979 through September 2026.

Both source CSVs are preserved in their original column order and numeric form. The app excludes negative sentinel values from plotted measurement series; it never converts those sentinels to zero or treats them as physical measurements.

## Scientific context and limitations

- Concentrations are dry-air mole fractions, expressed in ppm (μmol/mol).
- The MLO monthly mean record begins in 1958. NOAA metadata records the temporary move to Maunakea after the 2022 Mauna Loa eruption.
- The global marine-surface mean is a different product from the MLO station series, with separate network coverage and uncertainty.
- NOAA's trend column is provider-processed/deseasonalized; it must not be described as a raw monthly observation.

## App use

RIGOR presents recorded monthly values from both NOAA series, calculates the selected baseline-year mean, and reports change to the last available MLO observation. It is observational analysis only. No future concentration series, climate projection, or synthetic forecast is generated.
