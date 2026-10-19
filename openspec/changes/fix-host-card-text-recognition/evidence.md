# Evidence

## Observed red

The unchanged public `DifferenceCardRenderTests/aNarrowCardKeepsTheWholeLongSentenceByGrowingVertically` failed in session 82896 (exit 1, one test, 26.326 s): full-image Vision recognition threw e5rt error 13 before line crops or content assertions. Log: `.local-output/difference-vision-ocr-probe/original-public-narrow.log`.

Command: `VEYRANDI_CARD_RENDER_DIRECTORY="$PWD/.local-output/difference-vision-original-narrow" build-gate -- mise exec -- swift test --jobs 4 --experimental-maximum-parallelization-width 4 --enable-code-coverage -Xswiftc -Xllvm -Xswiftc -instrprof-atomic-counter-update-all -Xswiftc -warnings-as-errors --filter 'DifferenceCardRenderTests/aNarrowCardKeepsTheWholeLongSentenceByGrowingVertically'`.

The actual `long-narrow.png` SHA-256 is `051765c24187d56c1bfe698502847f5f9d5a115143e34c20419f8eacdcc7c24c` (1101 × 768).

## Candidate diagnostic

Modern Swift Vision CPU probe session 56193 exited 0. `.local-output/difference-vision-ocr-probe/modern-cpu-probe.log` records PID 67854, revision 3, accurate en-US recognition, exact CPU readback on the reported main stage, seven full-image observations and seven successful 12-pixel-expanded line requests on the same PNG. Exact financial text and the long category were returned. This is host diagnostic evidence only; it does not establish private ANE avoidance, native UI acceptance, or a passing card suite.

## Pending

Parent will run the unchanged public narrow boundary, then all card render tests after review. No green test, full check, or analysis is claimed yet.

## Prepared implementation

Strict OpenSpec validation passed before the helper edit. The helper now uses async revision-3 recognition and validates exactly one supported CPU plus selection readback on every reported stage. Both original tests are async; the image-edge predicate uses the equivalent native `.boundingBox.cgRect`. No expected phrase, forbidden phrase, crop expansion, image size, narrow-height, or amount assertion changed.

Scoped `swift-format lint --strict`, normal nested `swiftlint lint --strict` on both edited Swift files, and `git diff --check` passed. No compiler or test run was started during preparation.

## Original narrow boundary: green

The same public narrow test passed after the async helper change: session 9266,
exit 0, one test, 49.941 s. Exact command retained in
`.local-output/difference-vision-ocr-probe/modern-public-narrow.log`; it uses the
same jobs, coverage and warnings-as-errors flags as the recorded red, with export
directory `difference-vision-modern-narrow`. The newly rendered narrow PNG still
has SHA `051765c24187d56c1bfe698502847f5f9d5a115143e34c20419f8eacdcc7c24c`.
The unchanged sentence, amount and relative-height assertions ran successfully.
The complete render suite is now running; it is not yet claimed green.

## Complete original render suite: green

```sh
VEYRANDI_CARD_RENDER_DIRECTORY="$PWD/.local-output/difference-vision-modern-all" BUILD_GATE_TIMEOUT=10800 build-gate -- mise exec -- swift test --jobs 4 --experimental-maximum-parallelization-width 4 --enable-code-coverage -Xswiftc -Xllvm -Xswiftc -instrprof-atomic-counter-update-all -Xswiftc -warnings-as-errors --filter DifferenceCardRenderTests
```

Session 8698 exited 0. Both test functions passed, including all ten original
fixture cases and the narrow/wide case, in 2.032 s. Log:
`.local-output/difference-vision-ocr-probe/modern-public-all.log`. Expected
financial text, forbidden disclosure and strict native bounds passed without
changed assertions. The current full repository check is running; full analysis
and integration checks remain pending.
