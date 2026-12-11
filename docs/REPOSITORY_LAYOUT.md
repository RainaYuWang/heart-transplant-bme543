# Final repository organization

The root exposes seven user-facing measurement/review/comparison functions, plus the required DICOM reader and resampler. Names are unchanged so existing MATLAB commands and result schemas remain compatible.

- `preview_heart.m`: browse any DICOM with synchronized frame/slice controls and mark an interval.
- `wall_radial.m`: final manual inner/outer contours and eight-ray mean.
- `wall_retrace_frame.m`: independent replacement of exactly one measured frame, with history.
- `wall_endpoint_bias.m`: last-first repeatability audit without modifying the source result.
- `compare_wall_results_time.m`: supplied-workbook seconds-axis comparisons.
- `compare_wall_results.m`: CSV frame/selected-interval comparisons without a timing assumption.
- `compare_wall_radial.m`: general MAT comparisons across sites/studies, including a named reference when provided.
- `readDicom3D.m`, `resampleDicom.m`: required image loading; not competing measurement methods.
- `+wall/`: only dependencies of the final entry points.
- `+walltime/`: timing, endpoint audit and saving helpers needed by final entry points. The time export helper remains for previously saved timed results supported by single-frame review.
- `docs/`: final user guides.
- `tests/`: checks for the retained workflow.
- `report/`: literature evidence and writing outline; no uploaded patient data.
- `code that we try before/`: complete snapshot of commit `07c93d8`, including old code, guides, demos and tests. Shared final dependencies are intentionally duplicated only within this isolated archive.

The experimental `wall_radial_time`, old viewer `ht_exploration`, six-line `wall_thickness`, nearest-contour `wall_contours`, unit/timing diagnostics and demos are archived. The workbook comparator is the final timing route; absent timing is not guessed.

Do not recursively add the archive to MATLAB's path. Set the final root as Current Folder. To run historical code, start a separate MATLAB session and use only the archive root on the project path. Run `which wall_radial -all` if an unexpected version appears.

Historical measurement files are not migrated, renamed or rewritten. The reorganization changes code placement and documentation, not the thickness algorithm, calibration, saved frames or measurements.

Cleanup validation: all 85 tracked files from the pre-cleanup commit were preserved byte-for-byte in the archive (including legacy whitespace). All 43 active MATLAB files passed syntax parsing; the active package-reference audit found no missing dependencies. Portable radial, reference-toggle, single-frame review, time/endpoint, workbook timing and CSV comparison checks passed in Octave. MATLAB-specific desktop/export validation remains local.
