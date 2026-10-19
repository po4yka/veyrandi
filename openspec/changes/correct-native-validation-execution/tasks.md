# Tasks

## 1. iPhone rotation

- [x] 1.1 Requalify the installed phone orientation boundary, distinguish assertion failures from launch failures, and record actual captures and results. Change configuration only for a reproduced cause.
- [x] 1.2 Verify every supported phone pose, canonical Portrait cleanup and related native rotation cases with the original assertions; correct any reproduced configuration or lifecycle defect.

## 2. Native text pixels

- [x] 2.1 Record the existing native complete-phrase OCR red and add geometry regressions for the measured decorative-image and fractional capture boundary.
- [ ] 2.2 Crop real recognition input to the measured viewport, observe geometry green, and run complete EN/RU Manual methods on phone and iPad with unchanged OCR assertions; inspect captures.

## 3. Host Vision

- [x] 3.1 Requalify the real card recognition boundary, compare automatic with explicit supported device execution on the same pixels, and record actual results and limits.
- [x] 3.2 Preserve original request configuration when no request defect reproduces, and pass the complete card boundary with original accuracy and semantic assertions.

## 4. Integration

- [ ] 4.1 Pass repository checks, fresh analysis, the full phone Simulator gate and complete iPad lane with comparison mode; inspect affected native renders.
- [ ] 4.2 Review scoped diffs, record evidence, validate specifications, commit and push intended changes and make PR 13 ready for review without hosted CI.

## 5. Space menu delivery

- [ ] 5.1 Qualify the original Menu label's 44-point target against the existing all-root center-tap oracle and actual touch recipient; reject the candidate if native delivery still fails.
- [ ] 5.2 Preserve expanded and collapsed space context, remove temporary input diagnostics, and pass ordinary all-root menu and toolbar checks before final acceptance.

## 6. Populated Add presentation

- [x] 6.1 Compare the same populated medium chooser with an actual native expansion and unchanged enforced audit; inspect geometry, pixels and accessible text.
- [x] 6.2 Qualify a stable opaque semantic background at the original medium detent with the original content, actions and unfiltered audit, then remove the temporary expansion diagnostic.

- [x] 6.3 Inspect actual Add chooser and unsaved-form app-switcher cards, preserve the same real draft across hidden resumes, and verify exact retained input after showing amounts.

## 7. Export setup readiness

- [x] 7.1 Reproduce the original export fixture failure unchanged, retain a complete SDK result and inspect actual Overview AX and pixels before changing its readiness boundary.
- [x] 7.2 Verify the original account name, EUR currency and complete500 opening in its revealed native row before export and after relaunch; retain all original scope and no-delivery assertions and pass the complete method.
