---
name: ios-ui-prototype
description: Compare native SwiftUI variants for an unresolved UI design question. Use for variant briefs or isolated working comparisons; selection records a decision without production integration.
license: PolyForm-Noncommercial-1.0.0
---

# Native UI variants

Resolve one design question through a working comparison. Preserve the approved
product meaning. Keep prototype code, data, and evidence separate from production.
For a brief-only request, deliver the variant axes, shared data and constraints,
trade-offs, and interaction/validation plan. Stop before constructing the harness;
label proposed variants and unverified behavior. Working-comparison completion
criteria apply only when construction and inspection are in scope.

For a static or clickable HTML view of a screen, use
[iOS HTML mockup](../ios-html-mockup/SKILL.md). It keeps the Veyrandi devices, palettes,
fonts, and icons; a SwiftUI comparison stays in this procedure.

## Define the comparison

Read the relevant [design baseline](../../../DESIGN.md), feature contract, and
surrounding view. Name the unresolved question and its fixed constraints. Existing
owner decisions stay fixed unless the user asks to revise them.

Before you name the variants, research references with the Mobbin and 60fps MCP
servers. Follow [design reference research](../ios-html-mockup/references/design-research.md).

Use two or three variants when they can give useful, different answers. Name each
direction and its axis, such as hierarchy, density, or interaction. Color changes
alone rarely resolve a design question. If only one direction is useful, explain
why and use a focused exploration rather than padding the comparison.

Use the same data, financial semantics, required actions, and scenarios for every
variant. State the decision each variant helps and its cost. Choose representative
synthetic data; use [UI stress testing](../ios-ui-stress-test/SKILL.md) when difficult
values or recovery states could change the choice.

## Build an isolated native surface

Use SwiftUI and existing native controls in a local prototype surface. Present
one variant at full size with realistic surrounding content. Keep navigation,
input, sheets, and feedback native. Read
[SwiftUI expertise](../swiftui-expert-skill/SKILL.md) for the implementation topics
that apply. Use [motion design](../ios-motion-design/SKILL.md) only when custom
motion is part of the question.

Keep the prototype outside production imports and state. Use an existing
isolated render surface when suitable. A new app target, dependency, or project
graph change requires a separate authorized scope. Prototype interactions may
change isolated in-memory state; they must not write production records, contact
financial services, or request real user data.

Identify simulated results and services. A fixed presentation fixture can answer
a layout question; it is not a financial engine or evidence that a product flow
is complete. Implement each interaction needed to judge the stated question and
label any boundary that remains simulated.

## Provide comparison controls

Use a native selector outside the content under review. Switching variants should
give a direct comparison without an added content transition. Keep one selection
active and validate a restored selection before showing it.

Keep controls clear of the keyboard, sheets, navigation, and primary actions.
Read [native UI quality](../ios-build-test/references/native-ui-quality.md) when
safe areas, keyboard, resizing, or feedback affect the harness. Keyboard commands
must preserve text entry and system navigation. Use accessible labels and a
visible selection; a gesture or hotkey is an optional shortcut.

Add Replay only for motion that needs inspection. It resets presentation state,
not a save operation. It must not repeat a domain write or imply a new success.
Keep draft reset explicit so the comparison cannot silently lose test input.

## Verify and hand off

Inspect each variant through the same selected scenarios. Use
[accessibility](../ios-accessibility/SKILL.md) for adaptive layout and assistive
behavior, [privacy](../ios-privacy/SKILL.md) for sensitive presentation, and
[build and test](../ios-build-test/SKILL.md) for applicable execution and image
checks. Select the environments that can change the answer to the design question.

Report the variant, axis, useful context, trade-off, and prototype location.
State which interactions ran, which images were inspected, and which behavior
remains simulated or unverified. A rendered iPad layout is not installed iPad
interaction evidence. A screenshot is not motion or VoiceOver validation.

Complete the comparison when each useful variant is reachable, its selected
scenarios have outcomes, and the user has enough evidence to choose. Record the
selection and its unresolved details. Production integration is a separate
authorized task under the [development workflow](../../../docs/development-workflow.md).
Preserve prototype evidence unless the user authorizes its removal.
