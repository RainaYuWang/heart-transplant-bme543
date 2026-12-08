# Four-panel endpoint figure reproduction

`make_endpoint_panels.py` preserves the script used to create the final four-panel original-curve / endpoint-redraw figures. It produces both the selected-interval percentage view and a workbook-time view (NHP002 stays on a percentage axis when timing is unavailable). Endpoint spans show two observed measurements, not confidence intervals. Original curves are not corrected or replaced.

This optional report-only script uses Python with NumPy, Matplotlib and openpyxl. Normal measurement and result comparisons remain MATLAB workflows in the repository root.

```bash
python report/scripts/make_endpoint_panels.py measurements.json "README + 543 qlab volumes.xlsx" --output figures
```

The JSON is an array of four records in order `11mo`, `15mo`, `21mo`, `NHP002`. Each record contains `study`, `frames`, `curve`, `original_first_last`, and `redraw_first_last`. The last two fields are two-element arrays ordered first, then last; thickness is in mm. Use the matched original and endpoint-audit versions. The original project data used an earlier-upload match for the 11-month endpoint audit; this provenance is printed on the figure. Do not use this project-specific script with unrelated data or silently substitute new contour revisions. Data files are supplied separately and are not committed here.
