# Separate time-axis and endpoint-redraw experiments

These entry points are additions; previous measurements remain unchanged.
The shared drawing UI now hides previous references by default and offers
a Show/Hide toggle. Both frame-axis and time-axis tracing use this behavior.
Keep the new files, the `+walltime` folder, and the existing `+wall` folder
together in the project. All interface text and exports are in English.

## 1. Wall thickness over physical time

Run:

```matlab
results = wall_radial_time;
```

Choose **Use saved tracing** to select one existing `*_radial.mat` file
(not a plan). This reuses all contours and measurements and adds a time axis;
no redraw is needed. Alternatively, choose **New tracing** for the existing
three-slice workflow, including an inclusive frame range, one site at a time,
eight radial measurements, and optional previous-frame references via the
**Show previous reference** button (hidden by default). Completing the
outer contour advances automatically. Each visited frame is checkpointed.
Stop/Cancel retains saved data; this experimental entry point does not resume
an interrupted tracing session. Saved partial data can still be plotted using
**Use saved tracing**; missing measurements remain gaps.

Already resampled data can be supplied without resampling again:

```matlab
results = wall_radial_time(heart1);
% Optionally provide the matching source DICOM for metadata inspection:
results = wall_radial_time(heart1, 'C:\data\p045_2a.dcm');
```

### Timing must refer to a 3-D volume

The legacy DICOM reader does not retain time metadata. The new code separately
tries `dicominfo` on the source file. `FrameTime` and `FrameTimeVector` are
offered only when `NumberOfFrames` matches the number of loaded volumes. This
match is necessary for these candidates but does not prove the interpretation:
you must confirm that the timing refers to successive 3-D volumes, not slices,
exposures, or display playback. Metadata values and rejection reasons appear
in the Command Window and are retained with the timing record.

- `FrameTime` is interpreted as a constant interval in milliseconds.
- `FrameTimeVector` must contain one increment per volume, first increment
  zero, then positive increments. Cumulative increments give timestamps.
- Display frame rates, `CineRate`, and exposure duration are not used as clocks.
- If metadata cannot be read or its meaning is uncertain, enter a known
  **volume interval in ms**, or import a numeric CSV/TXT with exactly one
  column, no header, and one timestamp **in seconds for every original volume**.
  Variable intervals are supported. Record where that timing came from.
- If the timing is unknown, cancel. No artificial time axis is created.

If `dicominfo` reports corrupt lengths or duplicate fields, its returned
metadata is not used as a timing source. Missing fields after a failed or
warning-producing parse do not establish that the source file lacks timing.
Run `diagnose_dicom_timing`, select the original DICOM, and save the small TXT
report. This standalone diagnostic does not call `dicominfo`: it runs bounded
standard and legacy Sonos header scans and stops at the PixelData tag. It
exports only recognized numeric timing/geometry values and tag layout, not
image pixels or patient identifiers. Unsupported sequences/layouts are
reported explicitly. Its findings still require volume-mapping verification.

Time zero is the first selected frame. For example, frames 2 through 20 with
a verified 40 ms volume interval span 0 to 0.72 s. Selecting 19 frames gives
18 intervals. Time zero does not automatically mean ED; actual seconds do not
align cardiac phase across studies. No duration is inferred from heart rate,
number of frames, or the assumption that the chosen interval is one cycle.

Each run creates a new `wall_time_<timestamp>` folder. It contains
`*_radial_time.mat`, CSV with `Time_s` and `TimingSource`, and PNG/FIG plots.
The MAT stores the full timestamp vector, timing source, and selected times.
These new CSV filenames intentionally differ from legacy `_radial.csv`
exports so that the old frame-based comparator does not mix them in.

## 2. Last frame first, then first frame

Run:

```matlab
audit = wall_endpoint_bias;
```

Select the original result MAT file for one study/location. The exact first
and last frames of its saved range must both have measurements and image
previews. It never substitutes the nearest measured frame.

1. Draw the **last selected frame**: inner contour, then outer contour.
2. The **first selected frame** opens automatically. Draw both contours.
3. A comparison figure appears after the two passes (or after stopping).

Both redraws use the saved image previews and original spatial calibration,
so no DICOM loading, new slice selection, or new timing is required. The saved
previews are the original display normalized to 8-bit grayscale, rather than
the full source volume. Original outlines, original values, and the other
frame's outlines are hidden during drawing. Current-frame circle fitting and
eight-ray measurement are identical to the original method. Gray original
outlines appear only in the final audit figure.

Each run creates a separate `endpoint_bias_<timestamp>` folder:

- `endpoint_bias.mat`: original and repeated contours and measurements, order,
  status, and source-result path. Saved after each completed/skipped pass.
- `endpoint_repeatability.csv`: old and new values for each identical frame,
  signed difference in mm, and `100 * (redraw - original) / original`.
- `endpoint_gap.csv`: signed last-minus-first gap before and after redraw,
  the change in that gap, and each gap as a percentage of its first frame.
- `endpoint_bias.png` / `.fig`: contour overlays, bars, and comparison numbers.

Stop/Skip preserves completed measurements and leaves missing values as NaN.
No endpoint is forced to equal the other, and no automatic pass/fail threshold
is imposed. A last-first redraw checks repeatability and sensitivity to order
and reference outlines together; it cannot by itself establish a systematic
order bias. The selected endpoints may be different cardiac phases.

## Validation and limits

Portable core regression checks:

```matlab
addpath('tests')
run_time_bias_checks
```

MATLAB table/MAT export checks (require MATLAB):

```matlab
runtests('tests/test_time_bias_exports.m')
```

The portable time/bias checks and seven existing radial core check groups
passed in GNU Octave 9.4. The new MATLAB files also passed a syntax-parser
check. MATLAB itself, interactive drawing, DICOM timing extraction, and the
MATLAB-only table/MAT integration test were not run in the cloud. Actual
acquisition timing still needs to be established from the user's source data.

The new workflows reuse the original radial geometry and drawing UI. The
source length unit is still the project's **unverified cm assumption**;
displayed thickness is mm. Adding timing does not calibrate spatial units,
verify anatomical boundaries, detect ED/ES, or prove clinical recovery.
