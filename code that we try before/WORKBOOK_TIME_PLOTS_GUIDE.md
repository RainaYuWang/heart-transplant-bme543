# Wall thickness versus time from the Qlab workbook

Run in MATLAB from this repository:

```matlab
report = compare_wall_results_time;
```

1. Choose your existing RESULT **folder**, containing the original `*_radial.csv` exports. No ZIP or new tracing is required. Use only the versions you intend to compare; duplicate study/site exports are rejected.
2. Choose `README + 543 qlab volumes.xlsx`.
3. Plots and CSV tables are saved automatically in a new `wall_excel_time_...` folder inside RESULT. The Command Window prints its location. Original results remain unchanged.

This comparator is specific to this project's p045 postoperative studies (11, 15, 21 months) and NHP002/p002 reference. Do not use it for unrelated patients whose labels happen to contain the same months. It reads the `Dataset Info` sheet and matches **History**, not row order or DICOM filename suffix.

| Study | Workbook cell | Frame Rate (interpreted as frames/s) | Interval (ms) |
|---|---|---:|---:|
| 11 months | C77 | 29 | 34.482759 |
| 15 months | C76 | 21 | 47.619048 |
| 21 months | C78 | 34 | 29.411765 |
| NHP002 / p002 | C3 | Blank | Unknown |

The workbook supplies **Frame Rate**, not measured timestamps. Rates are interpreted as applying to successive 3-D volumes, with uniform intervals. This is external timing provenance, not timing recovered or verified from the DICOM header. NHP002 is omitted from seconds-axis comparisons while its rate is missing; existing frame-based plots remain usable.

Individual plots and between-study Mid comparisons use `time = (frame - first_selected_frame) / rate`. Thus N frames span N-1 intervals. The 11-month Mid/Basal comparison uses `(frame - 1) / rate` to preserve the original relative starting frames; it assumes both results came from the same acquisition even if their saved labels differ. Confirm that acquisition identity before interpreting the regional comparison.

Outputs: individual PNG/FIG plots; `mid_11_15_21_months_time`; optional `11_months_mid_vs_basal_time`; `thickness_over_time.csv`; `time_axis_inventory.csv`; `READ_ME.txt`. Missing measurements remain gaps. Thickness values, contours, and source spatial calibration are unchanged. The source-centimeter spatial assumption is still unverified.

Time zero is the selected starting frame, not independently confirmed end-diastole. No smoothing, cycle stretching, bias correction, or cardiac-phase alignment is applied. Different curve durations are retained and do not by themselves establish complete cardiac cycles or physiological differences.

Optional explicit paths:

```matlab
report = compare_wall_results_time('C:\path\RESULT', ...
    'C:\path\README + 543 qlab volumes.xlsx');
```

Requires MATLAB with `readcell` (R2019a or newer). No Image Processing Toolbox is needed for this replotting step. Dependencies are `+walltime/qlabRates.m` and `+walltime/uniqueFolder.m`. The original `compare_wall_results.m` and tracing programs are unchanged.
