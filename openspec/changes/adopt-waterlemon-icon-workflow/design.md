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
  are adjustable starting points; quality determines the shortlist, including
  no qualifying candidate. Specific edit requests skip unrelated exploration.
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

## Identity and material workflow refinement

This follow-up changes instructions and design contracts only; production TDD
is not applicable and exporter behavior stays unchanged. Review all profiles,
run independent scenario-based instruction evaluations with generation disabled,
and run skill integrity, strict spec, diff, and repository checks. A dry run
validates workflow decisions, not generated visual quality or native rendering.

## Corrections after the generated concept trial

The three teal sculpture studies exposed a narrow interpretation of the supplied
references, premature material rendering, weak metaphors, and an ineffective local
repair. Keep reference roles and ranked visual priorities in discovery. Generation
must carry usable visual inputs into the tool, separate hard constraints from
exploration variables, and name any missing reference input. Exploration owns
graphic studies before finish, complete-tile comparison, optical weight, authored
one-color checks, and the decision to refine locally or reject the batch. Style
profiles own concrete construction and visible failure signatures; they do not
choose a subject or silently fix the launcher palette.

Remove the automatic app-icon style choice from instructions and export metadata.
The CLI requires --style for app-icon targets and keeps the Linepop illustration
default. The explicit custom value supports noncatalog treatments; the prompt
handoff describes that treatment instead of a false catalog attribution.
This is a deliberate contract break; update all repository call sites.
Observe the missing-style CLI test fail before enforcing this boundary. Other
instruction changes need no production TDD or prose-matching tests.

Validation includes independent instruction execution on realistic requests and
a bounded live generation trial with supplied visual references. Inspect actual
graphic studies and the selected treatment, or reject the batch on observed
defects. Store trial images in ignored scratch output and record concise results
here; successful technical export or instruction compliance cannot certify taste,
user approval, or native rendering. No new production dependency is required.
