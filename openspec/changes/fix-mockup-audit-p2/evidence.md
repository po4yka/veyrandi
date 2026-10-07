# Evidence

Scope: confirmed P2 findings from the final 2026-10-07 audit. No production app
behavior changes. Prose corrections do not require production TDD. Executable
mockup repairs use test-first generated-content and event checks. Browser rendering,
VoiceOver, native navigation, and visual adaptation remain unrun because the
browser tool denied this task and alternate rendering paths. No workaround used.

## 9. Repayment credit balance

DESIGN.md and F-044 now preview a credit balance and require confirmation for an
overpayment. The text matches domain-model lines 266-268, product-decisions line
73, data-model line 131, and capital-life-models scenarios (100 - 70 - 40 gives
credit 10). Invalid input and failed save remain distinct. Both F-044 local links
resolve. `git diff --check` passed. TDD is not applicable to this prose correction.

Task 9 structured review (`autoreview --mode local --no-web-search --max-priority P2`)
passed on an isolated copy of the staged patch with no actionable findings.
Strict OpenSpec validation passed before implementation and before this commit.
