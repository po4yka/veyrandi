# Design

## Context

See proposal.md. The current preview has four older images and eight added poses. It is an isolated HTML artifact, not the app. The approved design 04 source remains under `artwork/veyrandi-norn/full-body-norse/sources/04-hood-norse.png`.

## Goals / Non-Goals

Deliver the corrected artwork and a trustworthy review page. Preserve earlier source PNGs. Do not add screens, native behavior, new colors, dependencies, or financial meanings.

## Decisions

- Keep a regular set and a compact set. Compact scenes use a close portrait plus a larger simple prop or gesture. Merely scaling the full waist-up PNG failed the audit.
- Keep two intentional framing classes: portraits and waist-up scenes. Match the older explanation and thread scenes to the newer waist-up reference without redesigning the face.
- Make size and theme controls govern all twelve cards. Use exact square image dimensions and responsive card columns. The gallery owns its review state; no application data is involved.
- Use the browser DOM as the public test boundary. Observe failing exact-size and appearance assertions before editing gallery behavior; then rerun the same assertions. Visually inspect identity, gesture, prop and crop because pixel identity cannot be claimed for generative edits.
- Record a dated exception in DESIGN.md for this character and its props. Other illustrations retain the flat-art rule. No production placement is authorized by this exception alone.

## Risks / Trade-offs

- Generative editing can change facial details. Compare each output with its input and reject material drift.
- Compact images omit lower clothing and nonessential ornament by framing. The visible hood, braid, linen and dark overdress must keep the selected identity.
- Browser CSS pixels do not prove native point sizes, VoiceOver, or Liquid Glass. No native test claim is made.

## Validation

Production TDD is not applicable: app behavior is unchanged. Gallery behavior uses red/green browser assertions. Artwork uses visual checks and PNG verification. Run strict OpenSpec validation, color-token checks, the relevant gallery checks, and `git diff --check`. Documentation changes require text and source-reference review.
