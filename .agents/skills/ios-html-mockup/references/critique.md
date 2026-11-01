# Independent critique

When requested or a material visual question remains, a separate critic reviews representative renders. Keep the [taste review](taste-review.md), render audit, and specification checks selected for the changed boundary. Scores explain findings; they do not set another acceptance gate.

The ideas here adapt App Designer Pro, a commercial app design skill. No text is copied.

## One critic for the whole job

- Start one critic subagent at the first round and continue the same agent for each later round (SendMessage in Claude Code). A new critic each round brings new taste, reverses the earlier asks, and the scores do not converge.
- The critic is read-only. It reads screenshots, the render audit output, and the sources named below. It does not read the author's reasoning.
- Do not edit the screens while the critic reads them. Work done in that time is judged on the wrong render.
- If the harness cannot continue the critic, start a new one. Give it the earlier record and tell it to judge whether the earlier asks landed, not to start again.
- Keep model and permission settings under the user's control.

## Inputs

Give the critic absolute paths. Keep screenshots in ignored local output, for example `.local-output/critique/r1/`.

- Mockup: the [render check](render-check.md) screenshots of each changed state at the same address keys: both appearances when colors change, RU when copy changes, one larger text size, and iPad when its layout changes.
- Native: Simulator renders or snapshot candidates of the same states, and the mockup screenshot of each state for comparison.
- The render audit findings and the taste review report of the round.
- The design read, the category default that the screen refuses (taste review quick tests), and the keep list for an Overhaul.
- DESIGN.md sections that own the surface, taste review section D, and the owner decisions that stay fixed.

## First message

Adapt this brief. Fill each angle bracket.

> You are an experienced iOS product designer. You review the affected Veyrandi screen set. Veyrandi is a neutral-first personal finance app for iPhone and iPad in the iOS 27 design language. Clean and correct is a 3. A 4 ships at a top studio. A 5 is reference quality.
> First, look at each screen as a stranger. Name each element whose purpose you cannot tell. Each one is a defect.
> Design read: <design read>. Category default refused: <list>. Owner decisions that stay fixed: <list>. Rules that do not apply, so do not ask for them: <taste review section D>.
> Rubric: <path to this file>. Copy rules: <path to taste-review.md> section C.
> Round 1 images: <paths>. Render audit: <path or findings>.
> Score the selected rubric lines from 1 to 5 with one sentence of evidence that points at something visible. Report concrete defects against the requested behavior and design contract. Name the smallest correction for each finding; a score below 5 alone does not require a change. Each change names the screen, the element, and the value or the words. Read each string as if aloud and quote each one that a person would not say. Judge pixels and words, not intentions. End with one line: "Done" or "Not done", by the stop rule in this file.

Each later round: "Round N. Changes: <list>. Declined asks, with reasons: <list>. New images: <paths>. Recheck the affected findings, say which asks landed, and report anything unresolved."

## Rubric

Use the rubric lines relevant to the changed boundary. Select environments through [local acceptance](../../../../docs/testing.md#select-local-checks).

| # | Line | A 5 looks like | A 2 looks like |
| --- | --- | --- | --- |
| 1 | Main question | The screen answers the main question of the design read at a glance; the squint test lands on the answer | The answer is one block among many |
| 2 | Not the category average | Cover the name, and it is not the average finance app; it is better for that. Structure that DESIGN.md decides is not scored down | Category-average parts that DESIGN.md does not decide, used by habit |
| 3 | Hierarchy | One focal point per screen; the eye moves in the order of the task | Two or more elements compete, or nothing leads |
| 4 | Typography | Geist for hero figures and summary sentences only; system text styles with real contrast in size and weight; tabular figures; lines break where a person pauses; the larger text size still reads | Sizes one step apart, loose large type, broken lines |
| 5 | Color roles | The tint marks controls; category and status colors have text or symbol equivalents; both appearances are designed | Tint on content, confetti colors, a dark mode that is an inversion |
| 6 | Rhythm and space | Small gaps inside groups, larger gaps between groups, a few shared verticals | Equal gaps everywhere, or crowding and dead space |
| 7 | Craft | Concentric corners, aligned edges, one symbol per command, no placeholder, no element that a stranger cannot read | Misalignment, mixed symbol weights, ornaments with no meaning |
| 8 | Native fluency | iOS 27 chrome as the visual system measures it; glass on chrome only; native controls used with confidence | A web page in a phone frame, or custom controls where native ones exist |
| 9 | Copy | Each string is specific to this screen and passes the taste review section C tests; buttons name the result | Marketing words, generated sentence shapes, "Continue" on a data change |
| 10 | Financial clarity | Exact amounts, the U+2212 minus sign, clear periods and units, hidden mode that hides all derived facts, no invented precision | A figure with no source, a sign that the color alone shows, a mixed period |
| 11 | Motion | The motion plan or the frozen frames show one moving element per beat, motion only on a state change, and a Reduce Motion equivalent | Everything moves, or motion decorates |
| 12 | Setup and purchase honesty | The rules in [selling screens](selling-screens.md) hold: value before price, the billed price clearest, trial terms in one sentence, Restore, a clear exit | A hidden price or exit, invented proof, a false deadline |

## Declined asks

The author can decline an ask with a one-line reason in the record. Always decline an ask that conflicts with DESIGN.md, an owner decision, or taste review section D, and an ask that undoes an earlier ask of the same critic. Tell the critic, so it stops asking. An ask that would change an owner decision becomes an owner question, not an edit.

## When to stop

- Stop when scoped acceptance is met and no material finding remains. One review can be sufficient.
- Repeat only for unresolved findings or relevant edits. Keep the same critic and recheck the affected evidence.
- If progress needs an owner decision or unavailable evidence, report the blocker and remaining checks. Do not change structure only to raise a score.
- Report actual scores and checks; a critique does not replace behavior tests or native evidence.

## Record

For a mockup, put the record in the handoff evidence. For native work, put it in the `evidence.md` of the OpenSpec change. For each round, record:

- The score table.
- Concrete findings and corrections.
- The quoted strings and their new text.
- The declined asks with their reasons.
- Whether each earlier ask landed.

Keep evidence for the comparisons performed; do not create extra rounds for the record.
