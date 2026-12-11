# Saved-result ray comparison and separate result panels

These are two independent entry points. Neither asks you to trace a contour,
load a DICOM, review an endpoint, or create a simulation. Neither edits your
original results. All labels and exports are in English.

## Preparation

1. Extract the code ZIP and set that folder as MATLAB Current Folder. Keep
   `+wallreport`, `+wall`, and `+walltime` next to the two entry-point files.
   Do not add the historical code archive recursively to the MATLAB path.
2. Put the final results you want to compare in a RESULT folder; subfolders
   are supported. Include one final version per dataset/site. For hc040 use
   the saved result cropped to original frames 2-20, not its old 1-31 version.
3. Use MATLAB R2022a or newer. Base MATLAB is sufficient for these analyses.
   No Image Processing or Statistics Toolbox is needed.

## A. Compare 8, 16, and 32 rays and make sensitivity figures

```matlab
rayReport = compare_wall_ray_counts;
```

Select the folder containing `*_radial.mat` result files, choose the horizontal
axis, then choose where to create the new output folder. A CSV or FIG alone
does not contain the saved contours needed for this calculation. Plan MATs
are ignored. If duplicate versions are found in the interactive workflow,
select one using the displayed path and frame range.

The program keeps the saved inner/outer polygons, fitted center, spacing,
frame range, and angular origin. It does not fit a new circle. Ray directions
are uniformly spaced in physical coordinates: 45, 22.5, and 11.25 degrees.
All eight original directions are present in the 16- and 32-ray samples.
Every original eight-ray measurement is checked against the recomputation.

Outputs in a new `wall_ray_counts_...` folder:

| File | Content |
|---|---|
| `sensitivity_*` PNG/PDF/FIG | One panel per study, with 8/16/32 curves |
| `differences_*` PNG/PDF/FIG | Signed 8-minus-32 and 16-minus-32 differences |
| `paired_differences.csv` | 8 vs 16, 8 vs 32, 16 vs 32; common valid frames only |
| `summary_by_ray_count.csv` | Mean, minimum, maximum, variation, valid counts per method |
| `frame_means.csv` | All three means, saved eight-ray mean, reproduction difference, quality notes |
| `all_32_ray_distances.csv` | Each physical angle and its local distance or reason for a gap |
| `ray_count_analysis.mat` | Numeric analysis, source paths, and per-frame geometry results |

An ambiguous intersection is a gap for any method using that direction.
The program does not silently average seven out of eight rays, choose a
convenient intersection, edit a boundary, or ask for another drawing.
Check valid-frame counts before comparing extrema. Pairwise comparisons
always use the same frames on both sides.

32 rays is a denser reference, not ground truth. Signed difference is A-B;
mean absolute relative difference is `mean(100*abs(A-B)./B)` on paired frames.
This analysis measures sampling sensitivity, not clinical validity.

## B. Show the original results in separate panels

```matlab
panelReport = plot_wall_results_panels;
```

Select a folder of original radial MAT or CSV results, the horizontal axis,
and an output parent. When a matching MAT and CSV coexist, the MAT is used.
This command is independent of command A and uses the **original saved
eight-ray means**, so it does not quietly switch your final measurement to 32.

Outputs in a new `wall_result_panels_...` folder:

- `results_*` PNG/PDF/FIG: at most six panels per page, separate figures by
  anatomical site, a shared y-axis within each site. Each panel shows its
  curve, mean line, minimum, maximum, and variation percentage.
- `summary_metrics.csv`: all displayed statistics, valid-frame counts,
  original frame range, calibration convention, and source file.
- `plotted_frame_values.csv`: the exact plotted values, with gaps preserved.
- `panel_summary.mat`: the numeric summary.

Reference IDs p067/p068 (including np067/np068) are labeled as normal references.
The stored MonthsPostop=67/68 values are retained in the inventory but are
not used to label them as postoperative visits. p040/hc040 is labeled HCM;
NHP002/p002 is a reference if you include it. p045 and the project 11mo/15mo/21mo
IDs are recognized as postoperative acquisitions. Unknown IDs remain labeled
by their saved dataset ID; diagnosis is never inferred from measured thickness.

## Horizontal axis and interpretation

- `percent` (default): selected frame interval mapped to 0-100%. This does
  not establish full-cycle coverage or common ED/ES alignment.
- `frame`: original frame numbers, without renumbering.
- `time`: elapsed seconds, only when **every** selected result already
  contains a valid saved time vector or frame interval. No fps is guessed
  from patient identity. If timing is absent, use percent or frame, or first
  prepare verified timed results using the existing timing workflow.

The reported mean is an arithmetic mean over valid frames. It is not a
time-weighted mean for nonuniform timing. Variation is
`100*(maximum-minimum)/minimum`, not EF, strain, or confirmed systolic thickening.
One valid frame has no reported variation. No uncertainty bands, smoothing,
phase shifts, clinical thresholds, or population significance tests are added.

## Optional explicit inputs

```matlab
files = {'C:\data\normal\np067_mid_radial.mat', ...
         'C:\data\normal\np068_mid_radial.mat', ...
         'C:\data\HCM_final\hc040_mid_radial.mat'};
rayReport = compare_wall_ray_counts(files, 'C:\data', true, 'percent');
panelReport = plot_wall_results_panels(files, 'C:\data', true, 'percent');
```

The output argument is a **parent** folder. Each run creates a new subfolder.
With explicit inputs, duplicate versions cause an explanatory error instead
of an interactive choice. `showFigures=false` saves figures without displaying
them. Outputs are saved numerically before plotting, so a graphics failure
does not erase the computed CSV/MAT data.

## Verification

`addpath('tests'); run_ray_report_checks` checks the numerical geometry,
source-eight agreement, invalid intersections, missing-frame handling,
paired statistics, CSV round-trip, labels, and timing requirements.
These are software checks, not additional patient measurements or report figures.
Native MATLAB dialogs and FIG export still need verification in MATLAB.
