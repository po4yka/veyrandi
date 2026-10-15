# Design

## Context

Follow-up of `fix-design-audit-r2-followups` (AS-7 label hyphenation, `lfOptionalIds()`). The mockup is an offline HTML artifact, so production TDD is not applicable. Chrome geometry checks and Node template tests are the red-green evidence.

## Decisions

- Labels: `.grp .cell .k` takes `overflow-wrap:normal`, `hyphens:none`, and `min-width:min-content`, so the longest word of a label stays whole and the value yields. A CSS-only answer cannot shrink a word that is wider than the whole row, so `fitLabels()` (same family as `fitTitles()` and `fitFigures()`) zooms such a label down to 0.7 and, at an accessibility size, down to the Body size. Rules that restated `overflow-wrap:anywhere` for labels are removed.
- Optional fields: the source of truth for "accepts blank" is the plan function of each form. The review lists, per form, the fields under "More options" and the plan code that accepts each blank. The Node test drives the real plan functions: for each form it blanks every field under "More options" in a valid draft and requires the plan to stay valid, and it blanks every other field and requires either a plan error (the field is required) or a non-blank default in the blank draft (the field is always filled by default).
- Pre-release policy: no compatibility path; a field moves between the two groups directly.
