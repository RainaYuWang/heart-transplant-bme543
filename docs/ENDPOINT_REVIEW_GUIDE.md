# Endpoint repeatability check

## Draw the last frame, then the first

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
check. MATLAB itself, interactive drawing, and the
MATLAB-only table/MAT integration test were not run in the cloud. Actual
acquisition timing still needs to be established from the user's source data.

The new workflows reuse the original radial geometry and drawing UI. The
source length unit is still the project's **unverified cm assumption**;
displayed thickness is mm. Adding timing does not calibrate spatial units,
verify anatomical boundaries, detect ED/ES, or prove clinical recovery.
