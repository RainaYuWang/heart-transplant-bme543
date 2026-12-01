# Compare the available RESULT exports

`compare_wall_results.m` is a **standalone file**. It does not require the
`+wall` folder, DICOM files, Image Processing Toolbox, or the original MAT/FIG
files. It reads the `*_radial.csv` exports and their embedded metadata, so
filenames such as `11mo__mid_radial.csv` (two underscores) work without renaming.

## Run in MATLAB

Save `compare_wall_results.m` in MATLAB's Current Folder, then run:

```matlab
report = compare_wall_results;
```

Select your ordinary `RESULT` folder in the folder dialog, then click
**Select Folder**. You do not need to create or select a ZIP file.
The original result files are not changed. You can also pass the folder path:

```matlab
report = compare_wall_results('C:\Users\hp\Desktop\RESULT');
```

CSV files are discovered in nested folders too: selecting a parent folder
containing `RESULT` is supported. Avoid including duplicate copies of a study.
Save this function with the exact filename `compare_wall_results.m` and run
`compare_wall_results`, not an older or renamed `compare_wall_radial` copy.
For optional archive input, pass a ZIP path explicitly; extraction uses a
temporary directory that is cleaned up automatically.

## Comparisons

The requested comparison includes:

- Mid-ventricular measurements at 11, 15 and 21 months.
- Basal and Mid measurements at 11 months.

At least two measured frames are required for a result to contribute a curve.
A partial Apical file containing only one measured frame is listed in the
inventory and excluded from cycle comparisons. Other unrequested locations
are also listed with their exclusion reason. Missing frames in an included
result remain gaps; they are not zeroed or interpolated.

The Mid comparison uses **0-100% of each full exported frame interval** to
display studies with different frame counts. This does not detect or align
cardiac phase. The 11-month Mid/Basal comparison uses original frame numbers
because those locations belong to the same study. Both figures use the same
y-axis limits and show thickness in mm (`10 mm = 1 cm`).

A repeat tracing can change the dataset label (for example, Mid `11mo2_`
versus Basal `11mo_`). The program compares the requested 11-month files
without requiring identical labels. It retains both labels in the legend,
prints a warning, and records the identity check in `READ_ME.txt` and the
returned report. The user must verify that these files represent the same
source acquisition before interpreting their original frame numbers together.
Matching postoperative months alone does not establish acquisition identity.

The program validates study identity, frame numbers, statuses, the mm/cm
conversion, and agreement between the saved mean and all eight ray distances.
It rejects duplicate study/site files, competing studies for the same
month/site, and synthetic files in the selected comparison.

## Outputs

A new `wall_comparison_<timestamp>` folder is created beside the ZIP, or inside
the selected extracted folder. It contains:

- `mid_11_15_21_months.png` and `.fig`.
- `11_months_mid_vs_basal.png` and `.fig`.
- `comparison_summary.csv`: four included groups when all requested data are
  present, with measured-frame counts, mean across measured frames in mm/cm,
  minimum, maximum, peak-minus-trough variation, and their frame locations.
- `file_inventory.csv`: every discovered export and its inclusion/exclusion reason.
- `included_frames.csv`: the included per-frame measurements and any gaps.
- `READ_ME.txt`: measurement and interpretation notes.

The summary mean is an arithmetic mean of the measured frame means. It is not
a population estimate. Minimum/maximum values are **observed extrema**, not
automatically identified ED/ES. Peak-minus-trough variation is not EF or a
verified systolic thickening fraction. No normal-range clipping or clinical
improvement inference is performed. Source spacing retains the original cm
assumption, which was not independently calibrated.

For scripted use, choose an output directory and optionally hide the figures:

```matlab
report = compare_wall_results('C:\data\RESULT', 'C:\data\comparison_output', false);
```

When an explicit output directory is reused, the program replaces its own
named comparison outputs. Default timestamped directories avoid that overlap.

## Validation

The supplied archive was processed end to end with GNU Octave 9.4 using the
same standalone code: CSV validation, group selection, both PNG plots and
summary exports completed. The rendered plots were visually inspected and
summary values checked independently against the source CSVs. This is not a
claim that MATLAB itself was run in the cloud. MATLAB-generated `.fig` files
should be created by running the script in MATLAB; Octave figure files are
not promised to be compatible with MATLAB.

A synthetic regression check is available in the repository:

```matlab
addpath('tests')
test_compare_wall_results
```
