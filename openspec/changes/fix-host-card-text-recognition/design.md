## Context

The existing public narrow-card test fails in full-image recognition with e5rt error 13. Modern revision-3 recognition succeeded on the same actual ImageRenderer PNG and all seven original line crops. This establishes an API-path distinction, not an ANE or operating-system root cause.

## Decisions

Use async `RecognizeTextRequest(.revision3)` on the existing macOS 26 host minimum. Keep rendering on the main actor. Select exactly one publicly supported CPU for every reported compute stage and verify readback; missing or ambiguous selection fails. Do not use deprecated `usesCPUOnly`, retry, choose another device, or swallow recognition failures.

Keep accurate recognition, the existing English/Russian fixture language choice, language correction, full-image orientation, zero minimum text height, and no automatic language detection. Keep the same 12-pixel expanded line crop and top-candidate concatenation. Convert native normalized bounds through `.cgRect`; preserve the exact strict image-edge assertion. Only the two callers become async. All expected and forbidden phrases and image dimensions remain unchanged.

## Validation

The existing public narrow test supplies the observed red. Run that same test for green, then all `DifferenceCardRenderTests` (ten parameterized fixtures plus narrow). Use the machine gate and four jobs. The diagnostic probe is evidence for the candidate API only; it does not qualify the test suite. Broader check and analysis remain separate required validation.
