# Design

## Context

Each selected form has its own FocusState and a keyboard ToolbarItemGroup containing Spacer and Done. Their original financial actions live in the Form or footer. Cash budget also has trailing Pause; Subscription's footer includes failure feedback. Main and QUAL selected sources were byte-identical before this change. DESIGN.md native controls and hidden-input rules apply; no new visual screen or HTML composition is introduced.

## Goals / Non-Goals

Goals: one enabled native Done only during existing input focus, complete min44 target and label, no save or raw change from Done, and warning-free complete original journeys.

Non-goals: broader toolbar-host replacement, a generic form abstraction, moving financial commands, changing keyboard types, focused field identity, numeric precision, timing, review retention, unknown outcomes or privacy projection.

## Decisions

For each selected host, retain its existing outer saved-state conditions. Inside them, show one confirmationAction ToolbarItem only when its existing FocusState is nonnil. Its unchanged Done command sets only that focus to nil. Put only a min44 frame and content shape on the whole native Button, with the existing label and identifier. Keep the default native toolbar style and font; do not add fixedSize or a plain/custom button style. Remove that host's keyboard ToolbarItemGroup and Spacer. No asynchronous work or new state is needed; all view state stays on the main actor. Cash budget may keep this small ToolbarContent property in its existing form extension to stay within the type-body limit; it still owns the same focus directly.

Keep the financial controls exactly where they are. In particular, do not hide Subscription's failure/footer content, replace Metadata's inline Review/Save/Retry authority, remove Cash budget Pause, or change either Cancel predicate. Existing typed-value revocation, name projection resets, hidden-state handling and currency changes remain untouched. Cash Pause and native Done share trailing capacity; their actual complete labels and touch targets must be inspected before claiming layout acceptance.

The public regression boundary is the five original Runtime9 methods listed in evidence.md, with unchanged finance/relaunch/recovery assertions, exact compiled selection, strict results, SDK warning arrays and own-AUT emitter capture. Recheck the original nine-method composition after integration. The combined Investment4 runner exercises different routes and cannot qualify these five hosts. Ordinary Account71.114s is a candidate control only; its largest Select All precondition failure gives no largest geometry credit.

The later phone run passes the original financial journeys, but does not supply explicit focused Done geometry and raw-retention checks for all five hosts. Extend those same complete methods after real input and before their original Review or Save. Reuse existing Done activations rather than adding a second tap. Bind one actual Done, its navigation bar and foreground window; retain original bar crops and synthetic window images, require the complete Done label and44-point target clear of the keyboard, then tap once and require keyboard and Done disappearance. Each caller checks its exact raw input, unchanged editor and absent review/saved acknowledgement before continuing the complete original journey. Cash budget category/name, Debt principal, Repayment principal, Record metadata note and Subscription amount already have real focus here; do not add a retap or another route to create it. A compact XCTest assertion helper serves these callers and Restore's controls-only capture. This is post-hoc coverage, not another production fix or a fabricated red.

## Risks / Trade-offs

Native trailing layout may expose a capacity issue at large text or compact height, especially beside Pause. Retain complete captions, input, min44 actions and original pixels; do not cap fonts, shorten labels or waive warnings. The original event stacks identify the framework path but not an SDK defect or the precise source dimension. No migration or compatibility path applies.
