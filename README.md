# Heart-transplant wall-thickness project

Final workflow: manually trace inner/outer myocardial contours on a fixed short-axis data slice, measure eight physical radial distances per frame, and compare the saved curves. This is an exploratory research measurement, not validated automated segmentation or a diagnostic tool.

## Start here

Download/extract the entire project and set its **root folder** as MATLAB's Current Folder. Keep `+wall` and `+walltime` beside the entry points. Use MATLAB R2022a or newer with an interactive desktop; initial DICOM resampling needs Image Processing Toolbox (`imresize3`). Existing-result comparisons do not need DICOM or that toolbox.

Do **not** use `addpath(genpath(projectFolder))`: it would also load the historical archive and can select duplicate functions. The root alone is sufficient; add `tests` separately only when testing.

| Task | MATLAB command | Input |
|---|---|---|
| Preview frames and mark a range | `[selection, heart] = preview_heart;` | Any single DICOM; view before measuring |
| Measure wall thickness | `results = wall_radial;` | One DICOM, slice selection and frame interval |
| Redraw one suspected outlier | `[reviewed, folder] = wall_retrace_frame;` | One saved `*_radial.mat`; choose one original frame number |
| Shorten a saved interval without redrawing | `[result, folder] = wall_trim_frames;` | One saved `*_radial.mat`; enter first/last original frame numbers |
| Compare 8/16/32 rays on saved contours | `report = compare_wall_ray_counts;` | Folder of final radial result MATs; no new tracing |
| Separate result panels and simple statistics | `report = plot_wall_results_panels;` | Folder of final radial MAT/CSV files; original eight-ray values |
| Check endpoint repeatability | `audit = wall_endpoint_bias;` | One saved result; redraw last frame, then first |
| Final time-axis comparison | `report = compare_wall_results_time;` | RESULT folder with CSVs, then supplied XLSX |
| Frame/selected-interval comparison | `report = compare_wall_results;` | RESULT folder with CSVs; no timing needed |
| General MAT-based site/study comparison | `comparison = compare_wall_radial;` | Folder with selected `*_radial.mat` files; supports incomplete collections and named reference datasets |

Use one chosen version per study/site when comparing. Single-frame review saves a separate version; it never silently substitutes that version in an old comparison. Choose the latest reviewed MAT when reviewing another frame. No ZIP input is required.

`wall_trim_frames` is also usable as a standalone file. It preserves retained contours, previews, ray distances and thicknesses, and saves MAT/CSV/FIG/PNG in a new folder. Original frame numbers and acquisition dimensions remain unchanged; selected-interval percentages and any saved elapsed times start at the new first frame. If the first frame changes, its ED/ES label becomes `unknown`. Old endpoint audits still refer to their original endpoints; a shortened interval needs its own endpoint audit. Do not mix the original and shortened copies in the comparison input folder.

For frame-range selection, preview first, mark FIRST/LAST, then run `wall_radial(heart)` to reuse the loaded dataset. Enter `selection.frame_range` when asked for the measurement range. See [preview instructions](docs/PREVIEW_GUIDE.md).

## Final measurement definition

For each frame, draw the endocardial contour, then the epicardial contour. Double-click to finish each. Completing the outer contour automatically saves the eight-ray mean and advances. Previous-frame reference contours start **hidden**; Show/Hide can be used without discarding an in-progress contour. Skip produces a gap.

A circle is fitted to uniformly spaced physical arc-length samples of the inner contour to obtain a center. Eight rays, separated by 45 degrees in physical coordinates, intersect the **drawn** inner and outer polygons. Their eight positive intersection distances are averaged. The fitted circles do not replace the boundaries. These are radial distances, not shortest distances or local wall-normal thickness.

Select corresponding anatomical levels separately for each acquisition. The short-axis data view is a fixed-depth plane, not an automatically reconstructed anatomical plane. A selected interval is not assumed to contain a complete cardiac cycle.

## Interpretation carried into the report

- **Spatial units:** source spacing is assumed to be cm and converted to mm once. DICOM metadata did not verify that assumption. Resampling does not establish units.
- **Time:** workbook Frame Rate is interpreted as successive volume frames per second: 11 months = 29, 15 months = 21, 21 months = 34. The volume-clock interpretation remains to be independently confirmed. The supplied p002/NHP002 rate is blank.
- **Duration:** `(last frame - first frame) / rate` gives the observed span, not a verified cardiac-cycle duration. A 16-frame interval contains 15 inter-frame intervals. Do not infer heart rate without confirmed cycle coverage.
- **Repeatability:** original/redrawn measurements compare the same image. Endpoint differences suggest tracing variability and possible drift; they do not by themselves prove a drawing-order effect or anatomical overestimation.
- **Scope:** the postoperative acquisitions represent follow-up of one case, not three independent patients. One normal reference does not define a normal range. No diagnostic or recovery claim follows from thickness alone.

## Documentation

- [Measurement and drawing guide](docs/RADIAL_THICKNESS_GUIDE.md)
- [8/16/32 sampling comparison and separate result panels](docs/RAY_COUNTS_AND_RESULT_PANELS.md)
- [Single-frame review](docs/SINGLE_FRAME_REVIEW_GUIDE.md)
- [Endpoint repeatability](docs/ENDPOINT_REVIEW_GUIDE.md)
- [Workbook time plots](docs/WORKBOOK_TIME_PLOTS_GUIDE.md)
- [CSV frame/percentage comparisons](docs/RESULT_COMPARISON_GUIDE.md)
- [Final-report literature review](report/LITERATURE_REVIEW.md)
- [Report outline](report/REPORT_OUTLINE.md)
- [Repository organization](docs/REPOSITORY_LAYOUT.md)

## Historical code

`code that we try before/` contains the complete pre-cleanup snapshot, including older LV-volume/EF, six-line, nearest-contour, diagnostic and demo code. It has its own dependencies so an old workflow can be inspected in an isolated MATLAB session. Its old README describes historical behavior, not this final workflow. Read its [archive notice](<code that we try before/ARCHIVE_NOTICE.md>) before using it.

No study DICOMs, workbook, source measurements or patient-specific result figures are committed as part of this cleanup.

## Validation

From the project root:

```matlab
addpath('tests')
run_radial_core_checks
run_reference_toggle_checks
run_single_frame_review_checks
run_time_bias_checks
run_qlab_time_checks
```

`tests/test_*.m` additionally cover MATLAB-specific table/MAT and desktop behavior; the standalone CSV comparison test is `test_compare_wall_results`. Portable checks can run in Octave. MATLAB desktop interaction and native exports have not been exercised in the cloud. These software checks do not establish clinical accuracy or correct source calibration.
