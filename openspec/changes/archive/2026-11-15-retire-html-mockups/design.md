# Design

## Context

Six main specs and four smaller ones hold requirements that name the mockups.
Most of them say "The mockup SHALL ..." and were the contract of an executable
HTML feature. Their native counterparts are partly built. The gap audit of
`complete-native-ui-inventory` lists what is missing, and step 1 of the plan
kept those requirements in `open-gap-requirements.md`.

Other active changes also touch these specs (see Decisions, item 4).

## Goals / Non-Goals

**Goals:**

- The main specs state no requirement whose subject is an HTML mockup.
- One requirement says how screens are designed and reviewed now.
- No check, test, hook, or CI step reads an HTML mockup.

**Non-Goals:**

- Turn the removed mockup requirements into native requirements. That would
  accept about 60 features as native scope; each native change adds its own
  requirement instead.
- Change app behavior, the color values, or the artwork review pages.
- Rewrite archived changes, completed tasks, or old `plans/` audits. They are
  history.

## Decisions

1. **Remove, do not convert.** A mockup requirement is removed with a reason
   and a migration note. Converting it to "The app SHALL" would claim native
   scope that the owner did not accept (for example, the business tools that
   the owner removed on 2026-11-11). Git history and
   `open-gap-requirements.md` keep the content.
2. **Edit only the native requirements that cite a mockup.** Six requirements
   keep their behavior and lose only the mockup subject. "Palette family"
   replaces the `pal` review key with the native rule: the store rejects an
   unknown palette id (`AppearanceWirePreferences.value()`), and the appearance
   session keeps its default value, Slate (`NativeAppearanceSession.load()`).
3. **Gated contrast reports and the token-matrix requirement go.** They read
   HTML pages. The stored-value gate of `tools/color_tokens.py --gate` stays
   under "Contrast floors" and "Category identity separation".
4. **Order with the other active changes.**
   - `fix-native-manual-rate-metadata-contrast` modifies "Contrast floors" and
     adds two manual-rate scenarios. Both deltas now use the same native
     Increase Contrast scenario. This change does not carry the two manual-rate
     scenarios, so it does not accept that change's scope. If that change
     archives first, copy its two scenarios into this block before this change
     archives; strict validation reports the omission.
   - `complete-native-ui-inventory` already removes "Capital and repayment
     mockup scenarios" and "Business mockup records and summaries", so this
     change does not remove them. It also adds two requirements whose names
     said "mockup" but whose behavior the app implements (payoff plans, capital
     growth, portfolio review). On 2026-11-15 they became "Capital and repayment
     review" ("The app SHALL") and "Debt priority and portfolio targets" in that
     change.
   - `isolate-mockup-browser-processes`, `refine-ask-ai-citations`,
     `refine-voice-transcript-layout`, and `sentence-review-drafts-summary`
     added only mockup requirements. On 2026-11-15 the owner chose to archive
     them first. Each open browser-render task is recorded as dropped, not
     done. The archives added 8 requirements to `development-workflow`, and
     this change removes them.
   - `correct-native-validation-execution` adds "Reuse mockup selector syntax
     without caching mutable DOM results", and its app-shell delta names the
     mockup in a scenario. `fix-native-settings-page-sizing`,
     `fix-native-financial-caption-contrast`, and `implement-native-charts`
     name a mockup or HTML in a scenario or a sentence. On 2026-11-15 the
     mockup selector requirement left its delta, and the other clauses lost the
     mockup or HTML subject.

## Risks / Trade-offs

- A removed mockup requirement can hold a rule that no native requirement
  states yet. Mitigation: `open-gap-requirements.md` covers the open gaps;
  for implemented features the native code and its tests hold the rule.
- Other sessions work in this checkout. Mitigation: each step stages explicit
  paths, and the file removals come after the guides and checks stop reading
  the files.
