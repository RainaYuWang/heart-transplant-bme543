# Historical code snapshot — not the final workflow

This is the complete repository snapshot at commit `07c93d8`, before final cleanup. It preserves older LV-volume/EF exploration, six-line tracking, nearest-contour methods, DICOM timing/unit diagnostics, demos, and the earlier guides/tests. Shared dependencies are intentionally copied here so the historical programs remain together.

For the final project, use the entry points in the repository root and its `+wall` / `+walltime` packages. Do **not** add this archive recursively to the MATLAB path (`addpath(genpath(...))`), because duplicate package/function names can shadow the final versions.

To investigate an old workflow, use a separate MATLAB session with only this archive folder on the project path and as Current Folder. Its original README and guides describe historical behavior and assumptions; they are not the final instructions. No historical approach is thereby validated or recommended. No measurement data have been moved into this archive.
