# Three-level, eight-ray wall thickness

Use **MATLAB R2022a or newer**, an interactive desktop, and Image Processing
Toolbox for DICOM resampling. Keep the entire `+wall` folder beside the entry
points. The older six-line and nearest-contour workflows are archived in `code that we try before/`.

## Start with one postoperative study

```matlab
results = wall_radial;          % Choose one DICOM; resample once
% Or reuse an already loaded structure:
results = wall_radial(heart1);  % No additional resampling
```

Run this final entry point directly; the old viewer and synthetic demo are archived.

1. Enter months after transplant, for example `11`, `15` or `21`. Leave the
   dataset ID blank to use `11mo`, `15mo` or `21mo`. If different datasets have
   the same month, supply different IDs. Use the correct ID for each study.
2. Choose **one shared output folder** for all studies and all locations.
   Measurements are checkpointed automatically in this folder.
3. Select an inclusive frame range. Use a complete cardiac cycle only if its
   boundaries can be confirmed; otherwise report the observed interval. Frame
   interval is optional: enter milliseconds only when known and constant.
   Record a cycle-start landmark such as `ED` if known; otherwise keep
   `unknown`. The code does not detect ED/ES or align cardiac phase.
4. In the short-axis preview, use the depth slider or type a slice number.
   Click **Set Apical to current slice**, **Set Mid to current slice** and
   **Set Basal to current slice**, then **Use these three levels**.
   Apical should be near the apex but still have a visible cavity; basal
   should be near the valves but below the valve plane. All three need
   closed myocardial rings. The three slices must be distinct, with Mid
   between the other two. Either depth-index direction is allowed.
5. Choose **one location** from the location list and measure its selected interval.
   When finished, its result plot opens and you can choose another location.
   Canceling the location list ends the session while retaining saved files.

This short-axis data view is `data(:,:,depth,frame).'`, the same plane
orientation used by the LV volume workflow. It is a fixed-depth data plane,
not an oblique reformat perpendicular to the anatomical LV long axis. Select
corresponding anatomical levels separately for every postoperative study;
identical depth indices across studies do not imply identical anatomy.

## Draw each frame without an Accept button

1. **Inner contour:** single-click successive points along the endocardial
   boundary. Double-click the last point to close the polygon. Do not trace
   papillary muscles projecting into the cavity as separate wall structures.
2. The fitted circle and its center appear in yellow, with eight rays at
   45-degree intervals. The circle only supplies a center; it does not replace
   your drawn boundary. A physical circle may look elliptical in raw pixel
   coordinates when horizontal/vertical voxel spacing differ; the display
   uses their physical aspect ratio.
3. **Outer contour:** single-click successive points along the epicardial
   boundary, then double-click to finish. The code computes all eight wall
   segments, records their mean, saves a checkpoint, closes this frame window
   and opens the next frame **automatically**. There is no result confirmation.
4. Each frame starts with the previous reference **hidden**, including both
   gray outlines and the small previous-frame image/measurement panel.
   Click **Show previous reference** only when you want that information.
   Click **Hide previous reference** to hide it again. You can toggle midway
   through either contour without losing points, changing stage, refitting,
   changing zoom, or advancing the frame. The reference is the **last measured
   frame**, not automatic tracking. Every new frame resets to hidden; the
   button is disabled when no previous measured frame exists.

Right-click or Backspace removes the last point of the contour being drawn.
**Redraw inner** restarts both contours in the current frame. **Redraw outer**
preserves a valid completed inner contour. Esc restarts the current contour.
**Skip frame** records a gap and advances without changing the reference
contours. **Stop and keep saved frames**, or closing the drawing window,
stops without committing the current unfinished frame.

The program pauses only when geometry is invalid, for example self-crossing
polygons, a fitted center outside the cavity, overlapping contours, or rays
with missing/multiple intersections. It explains the problem and offers
redrawing or skipping. It never silently uses fewer than eight rays.

The drawing controller waits for an explicit completed/skip/stop state using
`waitfor`. It does not use the previous ROI confirmation or `uiwait/uiresume`
mechanism. A late callback cannot erase an already completed frame.
The MAT measurement records whether its previous reference was ever shown
(`previous_reference_shown`) and the reference frame number. This records
reference exposure, not a diagnosis or statistical test of bias.

The portable `tests/run_reference_toggle_checks.m` verifies toggling during
partially drawn inner and outer contours, undo after toggling, preserved fit
and final thickness, and the hidden default for each new frame. It passed in
GNU Octave together with the radial core checks. The desktop graphics checks
in `tests/test_radial_render_ui.m` require MATLAB and were not run in the cloud.

## Exact distance definition

- Convert image `[column,row]` coordinates to physical mm using separate
  column/row spacing. Source spacing is **assumed cm**, as previously chosen
  for this project; a local multiplication by 10 converts it to mm once.
- Validate the drawn polygon without automatic smoothing or shape repair.
  Fit the inner circle to **240 uniformly spaced physical arc-length points**,
  so clusters of hand-drawn vertices do not receive extra weight.
- Use an algebraic circle fit as initialization, followed by geometric least
  squares: minimize squared radial residuals around the fitted center. Save
  the center, radius and RMS residual. The fitted center must be inside the
  actual cavity.
- From that center, cast eight rays at `0,45,...,315` degrees in physical
  coordinates; 0 points right, 90 points up. Each ray must have exactly one
  distinct positive intersection with each actual polygon. Duplicate hits
  at the same polygon vertex count as one. Tangential/overlapping or ambiguous
  cases are rejected when they do not provide a unique radial boundary pair.
- For ray `i`, `thickness(i) = outer_distance(i) - inner_distance(i)` in mm.
  Report the arithmetic mean of **all eight** positive values. Do not clamp
  measurements to an expected physiological range or remove outliers.

These are **radial distances**, not shortest contour distances, perpendicular
wall-normal distances or 3D thicknesses. An oblique ray can measure a longer
distance than local normal thickness. Fixed directions and fixed slices do
not track the same tissue during rotation or out-of-plane motion. The fitted
circle and eight-ray mean are a project measurement definition, not a claim
of clinically validated automated segmentation.

## Saved results and resuming

Each completed/skipped frame updates the location's MAT checkpoint and CSV.
MAT is written through a temporary file before replacing the previous
checkpoint. If Excel locks the CSV, MAT remains authoritative and a warning
asks you to close Excel. A new attempt can regenerate the CSV.

For example, the shared folder will contain:

```text
11mo_apical_radial.mat / .csv / .png / .fig
11mo_mid_radial.mat    / .csv / .png / .fig
11mo_basal_radial.mat  / .csv / .png / .fig
15mo_apical_radial.mat / .csv / .png / .fig
15mo_mid_radial.mat    / .csv / .png / .fig
15mo_basal_radial.mat  / .csv / .png / .fig
21mo_apical_radial.mat / .csv / .png / .fig
21mo_mid_radial.mat    / .csv / .png / .fig
21mo_basal_radial.mat  / .csv / .png / .fig
```

Each dataset also has `<ID>_radial_plan.mat` with the frame range and three
slice assignments. On a subsequent run, choose the same dataset, ID and folder
and **Use saved setup**. **Resume saved result** visits only `not_measured`
frames; existing measured/skipped frames are retained. **Redraw from start**
explicitly replaces that location's previous results. Different study data
are checked against saved dimensions, spacing and sampled data values to help
detect a wrong setup; still choose the correct study ID. Choosing new slice/range settings
requires matching results for all locations before comparing them together.

Each result includes all requested frames, statuses (`measured`, `skipped`,
`not_measured`), eight distances, mean mm/cm, both contours, fitted circle,
ray intersection coordinates, source dimensions/spacing and unit assumption.
It also stores an 8-bit display preview of each measured frame for review;
this is a display copy, not a replacement for the original DICOM. The result
figure's dropdown lets you inspect any saved measured frame and its eight
segments. Missing frames remain NaN and create gaps, not zero measurements.

The source unit tags previously reported 0 (None). The cm assumption remains
**unverified by DICOM calibration**. Resampling cannot resolve this.
`10 mm = 1 cm`; the code shows/exports both units without changing the underlying
measurement. No LV volume measurement is required.

## Compare the available results

```matlab
comparison = compare_wall_radial;  % Choose the shared result folder
% Or:
comparison = compare_wall_radial('C:\path\to\results');
```

The loader reads `*_radial.mat` and uses the **embedded dataset/site metadata**,
not guesses from filename text. Keep the `_radial.mat` suffix if renaming a
file. It rejects duplicate dataset/site pairs, incompatible study setups,
invalid ray data and mixtures of synthetic/real results. Older workflow MAT
files cannot be substituted. Partial collections are supported: missing
locations are reported rather than invented.

The general MAT comparator supports incomplete collections. With all nine
results, it creates six comparison figures:

- Three figures compare Apical/Mid/Basal within each postoperative study.
- Three figures compare the postoperative studies at each fixed location.

The x-axis is **0-100% of the requested frame interval**. Missing/unfinished
frames do not shorten the interval or get interpolated. Single-frame results
are omitted from cycle comparisons. Choose ranges starting at the same cardiac
landmark, ideally covering equivalent complete cycles. Percent normalization
alone cannot align ED/ES; unknown or inconsistent anchors are labeled as such.
Directions and anatomical levels must also be comparable across studies.

Figures (PNG/FIG), an inventory and a combined per-frame CSV are saved to a
new `comparisons_<timestamp>` subfolder. Individual location results remain
available. Curves are unsmoothed and missing frames remain gaps.

## Validation

Portable numerical and drawing-state checks can be run with:

```matlab
addpath('tests')
run_radial_core_checks
assertSuccess(runtests('tests/test_radial_workflow.m'))
```

The portable checks exercise known circular/square geometry, unequal voxel
spacing, true contour intersections, ambiguous geometry, uniform fitting,
twenty consecutive auto-completing frame states, redraw/skip/stop, and partial
cycle normalization. The MATLAB suite additionally checks MAT/CSV round trips,
duplicate rejection and recognition of nine results. They do not validate
manual boundary accuracy on ultrasound.

Cloud validation: all seven portable check groups ran successfully using GNU
Octave 9.4 against these same numerical/state functions, including twenty
consecutive auto-completing frame states. All MATLAB files passed static syntax
parsing. MATLAB itself is unavailable in the cloud; its table/file round-trip
suite, mouse interactions and figure exports have not been executed there.

Before a full measurement, try two or three real frames: finish both contours,
verify automatic advancement and the Show/Hide reference toggle, stop and resume,
then inspect the saved overlay and CSV. MATLAB-specific mouse interactions
and export behavior still require local MATLAB verification.

For the final p045 workbook-time plots, use `compare_wall_results_time` and the [workbook guide](WORKBOOK_TIME_PLOTS_GUIDE.md). For the supplied CSV-only comparison use [this guide](RESULT_COMPARISON_GUIDE.md). Neither workflow establishes complete-cycle coverage.
