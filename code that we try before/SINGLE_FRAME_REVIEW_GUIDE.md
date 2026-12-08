# Review one suspected outlier without redrawing the whole curve

In MATLAB, make this project folder the Current Folder, then run:

```matlab
[reviewed, folder] = wall_retrace_frame;
```

1. Select the original `*_radial.mat` for the intended study and location. Do not select a plan, FIG, CSV, or endpoint audit.
2. Select one **original frame number** to review. The frame must already have a saved measurement and image.
3. Enter a short reason (for example, unclear epicardial boundary) and choose the parent output folder.
4. Draw the inner contour, then the outer contour. Double-click to finish each. Completing the outer contour saves the new version automatically; no extra confirmation is required.
5. The updated curve and a before/after plot appear. The Command Window prints the new folder path.

The source MAT already contains the displayed image for each measured frame. No DICOM reload, slice reselection, or spatial resampling is needed. The image is the saved 8-bit display preview, not the full original voxel data. The original slice, spacing and eight-ray method are preserved. Old contours and numerical results are hidden while redrawing.

Only that frame's contours, fitted circle, eight radial measurements, and mean are replaced. Every other frame, including gaps, is retained. Closing the drawing window or choosing Skip keeps the original frame and creates no revised result. Review is manual: there is no automatic outlier detection, scalar editing, smoothing, or interpolation. A revised measurement can be either higher or lower.

Output is a unique `wall_frame_review_...` subfolder containing:

- Updated `*_radial.mat` and `*_radial.csv`, plus a new plot.
- `single_frame_before_after.fig` and `.png`.
- `REVIEW_NOTE.txt` with the frame, reason and numerical change.
- Original/new measurements and contours in `result.single_frame_revisions` inside the MAT. Reviewing an already revised MAT appends to that history.

Original files are never overwritten. To review another frame, rerun the command and choose the **newest revised MAT**, so earlier revisions are retained. One invocation reviews one frame.

## Update time plots or multi-study comparisons

Create a comparison folder containing **one chosen version per study/site**: the revised CSV for the reviewed study and the unchanged CSVs for the other studies. Then run:

```matlab
report = compare_wall_results_time;
```

Select that folder and the supplied Qlab workbook. This regenerates the time plots with only the reviewed measurement changed. Do not mix original and revised CSVs for the same study/site: the comparator rejects duplicates. Generated review subfolders begin with `wall_` and are intentionally not automatically substituted when scanning the original RESULT folder. Select the review folder itself for a single-study plot, or assemble the comparison folder explicitly.

A suspected outlier is a reason to inspect the image, not proof of a tracing error. Record why the boundary should be reconsidered rather than selecting a replacement to make the curve smoother. Endpoint repeatability figures describe the original measurement version; they should remain labeled as such if the main curve is later revised.

## Validation

`addpath('tests'); run_single_frame_review_checks` checks single-frame isolation, cancellation, prior revision retention, original image/spacing/timing, invalid inputs, and recalculation from contours rather than a supplied scalar. These core checks ran in GNU Octave. MATLAB desktop dialogs, mouse drawing and native MAT/table exports require MATLAB and were not executed in the cloud environment.
