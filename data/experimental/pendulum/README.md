# Experimental pendulum reference dataset

## Source and attribution

- **Dataset:** Damped Pendulum Dataset
- **Authors:** Enze Xu, Toon Tran, Hongjue Zhao, Yuchen Wang, Mengdi Huai, Huajie Shao
- **Original repository:** https://github.com/EnzeXu/Damped_Pendulum_Dataset
- **Source file:** cleaned_data/len1_cond1_1.csv
- **License:** Apache License 2.0 (full text is included alongside this file)
- **Research citation:** Xu et al., “Identifying Invariant Physical Dynamics Across Multiple Environments,” Transactions on Machine Learning Research (2026), https://openreview.net/forum?id=xvQYvYEGhj

The upstream dataset README states that this trace is from a 0.236 m pendulum, air-only damping condition, collected with a PASCO PS-3220 wireless rotary motion sensor. Sampling interval is 0.01 s; columns are time, measured angle, measured angular velocity, and a processed peak flag. The source reports local gravitational acceleration of approximately 9.799 m/s².

## How RIGOR uses it

The CSV is included unchanged as a real experimental reference trace. RIGOR reads and plots a downsampled view of the measured time-angle series in a separate panel, with a source label. It is not merged with the calculated ideal-pendulum curve and is not represented as a measurement made by the user.

The dataset contains 6,000 rows and the original header. It is included for provenance, offline access, and regression checks. RIGOR does not train a model on this file.

## Integrity checks

The automated test verifies that the file exists, loads more than 100 plotted samples, and that the source data contains the expected 6,000 records. It also checks that the peak marker series is present. Do not rewrite or normalize this CSV in-place; preserve the original file for reproducibility.

## Licence

Redistributed under the Apache License 2.0. See LICENSE-APACHE-2.0.txt. The original dataset's authors and source repository retain their attribution.
