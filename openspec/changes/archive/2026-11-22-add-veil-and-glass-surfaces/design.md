# Design

## Context

See proposal.md for the motivation. DESIGN.md section 9 (Surfaces, glass, and light) owns the design rules. The current state:

- `LumenCardModifier` in `Sources/VeyrandiUI/DesignSystem/LumenSurface.swift` fills a card with the opaque `Lumen.card` color and, in light appearance, two shadows. Only the Overview root uses `lumenCard`.
- `LumenRootBackdrop` puts the page color and the aurora behind each of the five roots and hides the scroll content background. The four roots other than Overview are native `List` views, so their rows keep the opaque system row background above the aurora.
- `.regularMaterial` fills three floating surfaces: `NativeRecordUndoBanner`, `NativeBudgetUndoBanner`, and the place card of `NativePlacesPage`. The pin capsules of the Places map also use it.
- `LumenAuroraContrastTests` checks the secondary ink on the page over each aurora mix. It does not know a card.
- The deployment target is iOS 26.0, so the Liquid Glass APIs need no availability gate.
- The active change `add-app-navigation-shell` has its own delta for the app-shell requirement "Tint and glass".

## Goals / Non-Goals

**Goals:**

- One veil and one floating glass surface in the design system, so that a later screen needs no new style.
- A contrast check that fails when a veil value, an aurora limit, or a text color goes below the floor.
- No change to text, actions, identifiers, navigation, or data.

**Non-Goals:**

- Pushed pages, sheets, forms, the space-name Menu, the example-data band, and widgets.
- The pin capsules of the Places map. A map can show many pins, and a glass effect for each pin has an unknown cost.
- A measured frame rate. Simulator captures show the appearance only.

## Decisions

### 1. The veil is the Lumen card with a translucent fill

`LumenCardModifier` fills with `Lumen.card` at the veil opacity and removes the two shadows. The hue wash, the lit edge, the radius, and the padding stay. With Reduce Transparency or Increase Contrast the opacity is 1. The Overview root gets the veil with no edit to its views.

Alternative: a system material fill. Rejected: a material blurs and tints with the system, so its color under text is not known and the contrast check cannot calculate it. A plain alpha fill has an exact color and costs no blur pass above the 30 frames-per-second aurora.

Alternative: `glassEffect` on cards. Rejected by DESIGN.md section 9: glass is not a content surface, and glass on many cards puts glass controls on glass.

### 2. The veil opacity is one token with a light and a dark value

The token is `veilAlpha` in `docs/design/color-tokens.json`, a top-level number for each mode, as `trackAlpha` is. The `lumen` section holds colors only, and each of its roles is a color set. `tools/color_tokens.py` writes the `LumenVeil` color set: the card color at `veilAlpha`. The Increase Contrast values are 1, so the color set itself is opaque with Increase Contrast. `Lumen.veil` reads the color set, and `Lumen.surface(reduceTransparency:)` gives the opaque card with Reduce Transparency. Start values: 0.60 light, 0.55 dark. On 2026-11-22 the owner asked for a more translucent veil after the first captures; the values are now 0.40 light and 0.35 dark. The income color is the limit: it has 4.52 to 1 at 0.30 in light appearance and goes below the floor at 0.25. These are review values: the owner selects the final values from the Simulator captures of task group 5.

Expected result of the contrast check: in light appearance the card is lighter than the aurora ground, and in dark appearance it is darker, so a veil moves the ground away from the ink. The check is still necessary for the tint and the status colors, which have less margin than the ink.

### 3. Root list sections take the veil through one row background helper

A design system helper, `lumenListRows`, gives the rows of a `List` the veil as their row background, with the same opacity and the same opaque form as the card. Each of the four root lists wraps its rows in one `Group` with the helper; a row that sets its own clear background keeps it. `NativeAccountList` is also a pushed page, so only `CapitalRoot` turns the veil on, with an explicit flag. The open record row of the Transactions list on iPad passes `false` outside Select mode, so that it keeps the system selection highlight.

The root header that the app injects (the example-data band) gets a clear row background in a list root. An opaque system row around the band was a second surface on a translucent screen; on the Overview root the band is on the open page already. The band itself does not change.

Alternative: replace the root lists with `ScrollView` and `lumenCard`. Rejected: it removes native swipe actions, selection, and list accessibility for a surface change.

### 3a. One section surface for list rows (owner decisions, second round)

The owner asked for a lit edge on list sections, rounded veil rows in the sidebar column of iPad, and a clean swiped row. One helper answers the three: `Sources/VeyrandiUI/DesignSystem/LumenListSurface.swift`. Each row draws its part of the rounded rectangle of its section, with the fill and the lit edge of a card, and clips the part that joins a neighbor. `lumenListRows` reads the sections of its content and gives each row its place. A long list states the place of each row itself, so that it stays lazy: the record rows of Transactions use `lumenSwipeRow`.

A swiped record row has its own rounded veil while its actions show. The row keeps native `swipeActions`; the iOS 27 overload with `onPresentationChanged` reports the state, behind `#available(iOS 27, *)`. On iOS 26 the row keeps the square end. Rejected: a measure of the row background (its geometry does not change during a swipe), `onAppear` and `onDisappear` of an action (the second does not fire when the actions close), and a search of the UIKit cell (a private view tree).

The lead of the Analytics root is outside the veil group and uses `lumenOpenRows`: no row surface and no separator.

### 4. One floating glass surface in the design system

A design system modifier applies `glassEffect` in a rounded rectangle. The two undo banners and the Places card use it in place of `.background(.regularMaterial, in:)`. The close and undo buttons in a banner keep `.buttonStyle(.plain)`, because a glass button on a glass surface is glass on glass. The glass is a background that takes no touch. A glass effect on the element itself took each touch in its shape, so a tap on the banner text no longer reached the row below; `NativeChartTests/testBudgetPaceChartAndBarsAppearForAnExpenseLimitBudget` found this. The material fill let that touch through, and the glass keeps that behavior.

### 5. A lint rule keeps the single source

A new `native_surface_material` rule in `.swiftlint.yml` finds `.glassEffect(` and the system material fills (`.ultraThinMaterial`, `.thinMaterial`, `.regularMaterial`, `.thickMaterial`, `.ultraThickMaterial`, and the `Material.` forms) in `App`, `Sources/VeyrandiUI`, and `Widgets`. `Sources/VeyrandiUI/DesignSystem` is excluded. The pin capsules of the Places map get a `swiftlint:disable:next` with the reason of the Non-Goals. The glass button styles are not findings.

### 6. Test boundaries

- Contrast: Swift Testing in `Tests/VeyrandiShellTests`, as pure color arithmetic on resolved colors. The existing test gets a ground with the veil above the aurora mix, and the text colors of the surface-layers spec.
- Opaque form: a unit test of the value that the modifier resolves for each environment (the opacity is 1 with Reduce Transparency or Increase Contrast).
- Lint: `./tools/lint.sh`.
- Appearance: Simulator captures with the `axe` skill. A hosted snapshot draws no glass, so no snapshot test claims the glass surfaces.

State stays where it is: the environment owns the accessibility settings, and no new observable state is added. All work is on the main actor.

## Risks / Trade-offs

- [The same requirement is in the delta of `add-app-navigation-shell`] → Task 4.2 gives that delta the same text, so that the later archive does not restore the old rule.
- [A hue wash and a veil over a strong aurora can make a tile look busy] → The owner reviews the captures before the values are final; the wash strength can go down in the same token review.
- [Snapshot baselines that show a Lumen card change] → Record the candidates, inspect each one, and accept only a changed surface. Normal CI does not record images.
- [A translucent row background can change the look of the system swipe actions and the selection] → Task 2.3 captures a swiped row and a selected row.
- [Glass above a moving shader has an unknown cost] → This stage has three glass elements, and two are transient. A measured check needs a device and is not in this change.
- [`App/NativeFirstLaunchView.swift` and three other files have uncommitted edits from other work] → This change does not edit them.
