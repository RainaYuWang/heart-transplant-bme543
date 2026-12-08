# Final report working outline

Working title: **Manual Radial Left-Ventricular Wall-Thickness Measurement in Serial Post-Transplant Ultrasound: An Exploratory Case Study and Repeatability Assessment**

This is a writing plan, not a completed clinical interpretation. Use the evidence and source-access notes in [LITERATURE_REVIEW.md](LITERATURE_REVIEW.md). Keep the final report focused on the final radial method; earlier approaches belong in a short design-history paragraph only if the course requires it.

## Aim

Develop and apply a reproducible manual MATLAB workflow to describe observed regional wall-thickness variation in available ultrasound frames at 11, 15 and 21 months after transplantation, with one user-designated normal reference, and assess sensitivity to repeated contouring.

## Introduction

Explain why wall motion/thickening and longitudinal echocardiographic follow-up are relevant. Distinguish conventional clinical wall-thickness measurements from this exploratory eight-ray metric. State the aim without promising automated segmentation, rejection detection or a clinical recovery score.

## Methods

1. **Data and inclusion:** serial acquisitions from one postoperative case, plus NHP002 as a single reference. State which locations were measurable and which were excluded for image quality. Do not describe the three visits as three independent patients. Verify acquisition identity for any within-study Mid/Basal comparison.
2. **Image processing:** legacy DICOM reader, isotropic resampling, fixed-depth short-axis data view, manual choice of anatomical level. Source spacing is assumed cm and converted to mm once; this calibration is not independently verified.
3. **Measurement:** inner/outer contours, physical arc-length sampling for fitted-center estimation, eight equally angled rays to actual contour intersections, arithmetic mean. State papillary-muscle contour convention and rejection of invalid intersections. No smoothing or automated segmentation.
4. **Frame/time axis:** exact measured frame ranges; supplied workbook rate and cell provenance. Distinguish actual elapsed-time estimates from percentage of selected interval. Do not infer a heart rate from an interval whose complete-cycle coverage is unconfirmed.
5. **Repeatability:** redraw last selected frame first and first selected frame second, with original outlines hidden. Specify the signed-difference convention. Original and redraw are both measurements, not truth versus error. The 11-month audit was matched to an earlier upload by original values and frame IDs.
6. **Single-frame reviews:** describe the selection reason, original and revised values, unchanged frames, and retained revision history. Label the exact analysis version. Retain original curves for the drift audit; a later replacement is not an independent repeatability observation unless planned as one.

## Results and proposed figures

- **Figure 1:** method illustration: image, inner/outer contours, fitted center and eight wall segments.
- **Figure 2:** Mid curves at 11/15/21 months using workbook-derived elapsed time. Report observed spans, not confirmed cycle durations; retain unequal lengths.
- **Figure 3:** four panels of original curves with first/last independent redraw markers and observed two-measurement spans. NHP002 needs a percentage/frame axis while its rate is unknown. These spans are not confidence intervals. The reproduction script is in `scripts/`.
- **Optional Figure 4:** available 11-month Mid/Basal comparison after checking source acquisition identity.
- **One compact table:** retained frame range/count, mean/minimum/maximum thickness and paired endpoint changes. Label `(maximum-minimum)/minimum` as observed peak-to-trough variation, not EF or verified ED-to-ES thickening. Identify excluded/unclear locations.

Populate final numerical results only after deciding which single-frame revisions are retained. Do not mix old drift measurements with a newly revised main curve without labeling the different versions.

## Discussion

Start with what the workflow demonstrated and the descriptive differences observed. Compare the direction of variation with physiology, then explain why exact clinical thresholds are not transferable across definitions, planes and calibration. Use transplant literature to discuss possible influences, not to attribute the observed curves to edema, rejection or recovery without corroborating records.

Discuss possible observer drift and image ambiguity as measurement limitations. A consistent sign of some endpoint differences suggests a tendency worth reporting; it does not isolate reference-overlay, order, session or learning effects. A first-last mismatch is not itself drift when the frames may show different cardiac phases.

## Limitations

One postoperative case; one reference; incomplete regional visibility; uncertain complete-cycle coverage and volume-rate interpretation; unverified spatial calibration; fixed plane and no tissue tracking; radial rather than wall-normal distances; manual boundary uncertainty; very limited repeat observations and potentially selective frame review. Eight rays within a frame are spatial samples, not eight independent subjects or repeat tracings.

## Conclusion

The final workflow supports documented frame-wise radial measurements, descriptive comparisons and targeted review. Any clinical inference requires better calibration, comparable acquisition planes, verified phase/timing and a broader validation dataset. Do not conclude that the observed thickness differences alone establish transplant recovery or rejection.
