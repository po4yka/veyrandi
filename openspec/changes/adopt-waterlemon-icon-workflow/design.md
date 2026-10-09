# Design

## Context

See proposal.md. Skills share one canonical folder and a content lock. Existing
mockup work is user-owned. The Apple deployment floor remains iOS 26.

## Goals / Non-Goals

Provide usable style instructions, safe local export, and a tested Composer
procedure. Do not change app code, produce a production icon, install dependencies,
or copy rights notes or license files.

## Decisions

- Keep one entrypoint and 24 short style references instead of repeated skills.
  DESIGN.md owns colors and placement. Style references own geometry, material,
  composition, scale risks, and flat illustration adaptations.
- Use Python standard library and sips through argument arrays, not shell text.
  The public boundary is an export CLI requiring --source, --subject, --target,
  with optional --style, --palette JSON and --output-dir. Prompt generation stays
  an agent workflow; the manifest records intended values, not verified palette.
- Snapshot source bytes into a private temporary output directory before decoding.
  Publish only after all conversions and checks pass, using a unique atomic run
  directory. Preserve originals and alpha. No latest-file selection or vector tracing.
- Add archive source validation to the existing skill verifier. No legacy path or
  weakened checks for other source types. Test the CLI on isolated copies.
- Use the installed native Icon Composer UI to author real documents. Do not guess
  its private format. Save smoke artifacts only under .local-output.

- Begin with an evidence-based application brief. Use symbol, material, and
  composition as independent choices. Three distinct concepts and two finalists
  are bounded defaults; specific edit requests skip unrelated exploration.
- Compare actual renders at matched fidelity, dimensions, and backgrounds. Use
  observable strengths and defects rather than invented scores or user approval.
  Limit targeted repairs to two per selected direction.
- App-icon concept renders may include intrinsic material and purposeful lighting.
  Production preparation separates authored texture from native glass, shadow,
  and mask treatment; unsupported material stays explicit rather than promised.
  This does not change flat in-app surfaces or authorize production artwork.

## Risks / Trade-offs

- Generated colors can differ from prompts: inspect output; report the distinction
  between requested palette and measured properties.
- sips and Composer are macOS tools: fail with an actionable message when absent.
- Native effects can differ by OS: inspect effects 26 and 27 separately.
- Current mockup edits can move during this task: make narrow edits and compare
  against the starting copies before final validation.

## Validation

Production TDD is not applicable to prose. Use observed CLI red/green slices for
archive support and export behavior, then boundary regressions, one generated
illustration and a temporary Composer document. Run strict OpenSpec validation,
skill validation, diff checks, and the repository check under build-gate.

## Identity and material workflow refinement (2026-10-08)

The earlier follow-up changed instructions and design contracts only; production TDD
was not applicable and exporter behavior was unchanged. Review all profiles,
run independent scenario-based instruction evaluations with generation disabled,
and run skill integrity, strict spec, diff, and repository checks. A dry run
validates workflow decisions, not generated visual quality or native rendering.

## Current tooling revision (2026-10-09)

Keep the revised target defaults and square-source resizing behavior. Use explicit
UTF-8 for tool output, manifests, and the returned artifact path. Archive sources
retain a nonempty license status; `NOASSERTION` records unstated terms without
requiring a license file. Cover these boundaries with observed red/green tests.
Record current checks separately from earlier instruction-only results.
