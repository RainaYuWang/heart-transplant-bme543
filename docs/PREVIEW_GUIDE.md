# Preview a heart before measuring wall thickness

From the final project root, run:

```matlab
[selection, heart] = preview_heart;
```

Choose any one DICOM, such as p067, p068, p069 or p040. The viewer shows a long-axis data plane and a short-axis data plane at the same original frame number. Use the sliders below each image to choose clear slices; these are data-axis views, not automatic anatomical reformats.

- **Original frame** slider or number box: select an exact original frame.
- **Previous / Next**: move one frame at a time.
- **Play to last frame / Pause**: preview movement. Playback stops at the last available frame and does not loop. Playback speed is arbitrary and is not the acquisition frame rate.
- **Mark current as FIRST / LAST**: record a candidate measurement interval. Marking pauses playback.
- **Finish preview / return range**: print the selected range in the Command Window and return it in `selection.frame_range`.
- Closing the window cancels selection; no result or contour is changed or saved.

To measure without reading/resampling the file again:

```matlab
selection.frame_range   % Note the original first and last frame numbers
results = wall_radial(heart);
```

Enter those same numbers in the First frame / Last frame dialog. Slice choices for the measurement plan are still made in wall_radial; the preview's short-axis slice is only a viewing aid. If resuming an older saved setup, check its range before using it. If preview was cancelled, `selection` is empty.

The preview does not detect ED, ES or a complete cardiac cycle. Use a fixed, clear slice and compare repeated cardiac phases, ideally with ECG or the matched volume measurements. A movie containing only one contraction/relaxation segment may not include two identical phase endpoints. Do not force the first/last frame into being a complete cycle.

The supplied Report_CU document states that the user selected a cycle, but does not list original first/last or ED/ES frame numbers for p067, p068, p069 and p040. Its composite volume graph uses percentage from ED. That figure alone cannot recover original frame indices. Obtain the source DICOM filenames and frame-indexed volume exports from the volume analyst for exact matching.

The historical viewer was `ht_exploration.m` in `code that we try before/`; it hard-codes three postoperative files. The new viewer accepts any selected file and needs only the final root dependencies. Do not add the archive to the MATLAB path.

Validation: syntax/dependency checks performed; MATLAB desktop playback and mouse controls have not been executed in the cloud environment.
