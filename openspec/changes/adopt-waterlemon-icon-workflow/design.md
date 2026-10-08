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
  DESIGN.md owns colors and placement. Style references own geometry and line work.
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
