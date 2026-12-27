# 24-hour measured battery open-circuit-voltage relaxation data

## Provenance and attribution

- Dataset: *24-hour raw OCV relaxation dataset for rechargeable batteries with different chemistries*.
- Authors: VOICILA Iulian-Teodor, ENACHE Bogdan-Adrian, VILCIU Irina, and SERITAN George-Calin.
- Institution: National University of Science and Technology POLITEHNICA Bucharest.
- IEEE DataPort DOI: https://doi.org/10.21227/651q-8v82
- Dataset mirror: https://github.com/BulyK47/battery-datasets
- Licence: Creative Commons Attribution 4.0 International (CC BY 4.0); full text included in LICENSE-CC-BY-4.0.txt.

## Measurements

The source describes eight real rechargeable cells across six chemistries. After charge-based or discharge-based SOC conditioning, each cell's open-circuit voltage was monitored for 24 hours after disconnecting the source/load. Sampling is one minute (1,441 timestamps including 0 h and 24 h). Ambient conditions are 23 °C ± 2 °C and 65 ± 20% relative humidity; measurement instrument input impedance is 10 GΩ.

| Cell index | Battery ID | Chemistry | Manufacturer / source code | Form factor | Capacity | Nominal voltage | Internal resistance |
|---:|---|---|---|---|---:|---:|---:|
| 1 | BATT_001 | LiFePO4 | Lithium Werks / APR | 18650 | 1100 mAh | 3.3 V | 12.6 mΩ |
| 2 | BATT_002 | LiFePO4 | BSE | 18650 | 1500 mAh | 3.2 V | 35 mΩ |
| 3 | BATT_003 | NMC (LiNiMnCoO2) | Samsung / SG | 18650 | 2500 mAh | 3.6 V | 18 mΩ |
| 4 | BATT_004 | LiCoO2 | LG / LG | 18650 | 1500 mAh | 3.65 V | 20 mΩ |
| 5 | BATT_005 | LiCoO2 | Shenzhen / OEM | 18650 | 1200 mAh | 3.7 V | 30 mΩ |
| 6 | BATT_006 | LiPo | Liter Energy / LI | 10450 | 2500 mAh | 3.7 V | 47 mΩ |
| 7 | BATT_007 | NiCd | ARTS Energy / AR | AA | 800 mAh | 1.2 V | 30 mΩ |
| 8 | BATT_008 | NiMH | Auchan / AU | AA | 1500 mAh | 1.2 V | 35 mΩ |

## Included source files

All 16 OCV CSV files from the dataset's 24-hour relaxation folder are included unchanged. APR and BSE source files include multiple SOC traces in each CSV. The other six cells have a full-charge trace and a full-discharge trace. Across the 16 CSV files, the source contains **30 measured voltage traces** (not 30 generated curves). Each CSV has 1,441 measurement rows plus a header.

File names preserve the source dataset's `charge` and `discharge` conditioning convention. The mission uses the exact source column matching the selected cell index and SOC. It rejects combinations not present in the corresponding CSV; it never estimates or interpolates a missing SOC trace.

## How RIGOR uses the data

The default experiment selects BATT_001 (APR / LiFePO4), 80% SOC, charge conditioning. When an opposite-conditioning trace at the same SOC exists, it is shown in a second panel for a direct measured charge/discharge comparison. Metrics (initial, 1 h, 6 h, and 24 h voltage; relaxation change) are calculated from the actual selected CSV rows. No equivalent-circuit fit or state-of-health estimate is claimed.

## Citation

Voicila, I.-T.; Enache, B.-A.; Vilciu, I.; Seritan, G.-C. (2026). *24-hour raw OCV relaxation dataset for rechargeable batteries with different chemistries*. IEEE DataPort, Version 1. DOI: 10.21227/651q-8v82.

Related article: Voicila et al. (2025), *Enhanced OCV Estimation in LiFePO4 Batteries: A Novel Statistical Approach Leveraging Real-time Knee/Elbow Detection*, Batteries 11(5), 186. https://www.mdpi.com/2313-0105/11/5/186

The project reproduces raw measurement columns, not third-party software, workbooks, graphical assets, or the source repository's website.
