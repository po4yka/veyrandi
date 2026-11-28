# SwiftUI Liquid Glass Reference (iOS 26+)

## Table of Contents

- [Overview](#overview)
- [Availability](#availability)
- [Core APIs](#core-apis)
- [GlassEffectContainer](#glasseffectcontainer)
- [Glass Button Styles](#glass-button-styles)
- [Morphing Transitions](#morphing-transitions)
- [Modifier Order](#modifier-order)
- [Complete Examples](#complete-examples)
- [Design System Notes](#design-system-notes)
- [Best Practices](#best-practices)
- [Checklist](#checklist)

## Overview

Liquid Glass is Apple's new design language introduced in iOS 26. It provides translucent, dynamic surfaces that respond to content and user interaction. This reference covers the native SwiftUI APIs for implementing Liquid Glass effects.

**Veyrandi uses Liquid Glass for controls and each element that floats above content** (DESIGN.md section 9, Surfaces, glass, and light). Do not convert content to glass effects.

## Availability

The deployment target is iOS 27.0. Call the Liquid Glass APIs directly. Do not add `#available` gates or material fallbacks for them.

## Where Glass Belongs

- Use glass for controls that float above content: toolbar items, floating buttons, and tab bars. The system draws these.
- Also use glass for a custom element that floats or that is a control and not a row: a period control, a chip, a banner. Use `glassEffect` or a glass button style, not a material fill such as `.regularMaterial`.
- Do not apply `glassEffect` to content such as cards, list rows, and text blocks. Content uses the veil of the design system or the open page.
- Never add `glassEffect` to a view that is already inside a system bar, a sheet, or another glass surface. Veyrandi exception: a sheet can have one primary action with the system glass button style, docked at the bottom, and no other glass (DESIGN.md section 9).
- A custom glass element with one line is a capsule. With more lines it is a rounded rectangle with `Lumen.rowRadius`. Its padding comes from the spacing scale, and adjacent glass elements share one `GlassEffectContainer` (DESIGN.md section 9).
- Use a system `Picker` with `.pickerStyle(.segmented)` for a segmented control. It gets the system appearance. Do not build one from glass buttons.

## Core APIs

### glassEffect Modifier

The primary modifier for applying glass effects to views:

```swift
.glassEffect(_ glass: Glass = .regular, in shape: some Shape = DefaultGlassEffectShape())
```

The examples below show the label of a custom floating control, not content.

#### Basic Usage

```swift
Label("Filter", systemImage: "line.3.horizontal.decrease")
    .padding()
    .glassEffect()  // Default regular style, capsule shape
```

#### With Shape

```swift
Label("Sort", systemImage: "arrow.up.arrow.down")
    .padding()
    .glassEffect(in: .rect(cornerRadius: 16))

Image(systemName: "star")
    .padding()
    .glassEffect(in: .circle)

Label("Today", systemImage: "calendar")
    .padding(.horizontal, 20)
    .padding(.vertical, 10)
    .glassEffect(in: .capsule)
```

### Glass

#### Available Styles

The `Glass` type exposes three static values — there is no `.prominent`:

```swift
.glassEffect(.regular)   // Standard glass appearance (most common)
.glassEffect(.clear)     // Nearly invisible glass surface
.glassEffect(.identity)  // No-op / pass-through glass
```

To make a surface appear more prominent, increase the tint opacity instead of reaching for a non-existent `.prominent` property.

#### Tinting

Add color tint to the glass:

```swift
.glassEffect(.regular.tint(.blue))
.glassEffect(.regular.tint(.red.opacity(0.3)))
```

#### Interactivity

Make glass respond to touch/pointer hover:

```swift
// Interactive glass - responds to user interaction
.glassEffect(.regular.interactive())

// Combined with tint
.glassEffect(.regular.tint(.blue).interactive())
```

**Important**: Only use `.interactive()` on elements that actually respond to user input (buttons, tappable views, focusable elements).

## GlassEffectContainer

Wraps multiple glass elements for proper visual grouping and spacing.

**Glass cannot sample other glass.** The glass material reflects and refracts light by sampling content from an area larger than itself. Nearby glass elements in different containers will produce inconsistent visual results because they cannot sample each other. `GlassEffectContainer` gives grouped elements a shared sampling region, ensuring a consistent appearance.

```swift
GlassEffectContainer {
    HStack {
        Button("One") { }
            .glassEffect()
        Button("Two") { }
            .glassEffect()
    }
}
```

### With Spacing

Control the visual spacing between glass elements:

```swift
GlassEffectContainer(spacing: 24) {
    HStack(spacing: 24) {
        GlassChip(icon: "pencil")
        GlassChip(icon: "eraser")
        GlassChip(icon: "trash")
    }
}
```

**Note**: The container's `spacing` parameter sets the distance at which glass shapes merge. It need not equal the layout spacing. Inspect the result.

> Source: "Build a SwiftUI app with the new design" (WWDC25, session 323)

## Glass Button Styles

Built-in button styles for glass appearance:

```swift
// Standard glass button
Button("Action") { }
    .buttonStyle(.glass)

// Prominent glass button (higher visibility)
Button("Primary Action") { }
    .buttonStyle(.glassProminent)
```

### Custom Glass Buttons

Use the glass button styles. Do not apply `glassEffect` to a `Button` by hand when a style fits:

```swift
Button("Settings", systemImage: "gear") { }
    .buttonStyle(.glass)
```

Do not use `buttonStyle(.glass)` or `glassEffect` on a view that is already inside a system bar, a sheet, or another glass surface. The one primary action of a Veyrandi sheet is the exception (rule above).

## Morphing Transitions

Create smooth transitions between glass elements using `glassEffectID` and `@Namespace`:

```swift
struct MorphingExample: View {
    @Namespace private var animation
    @State private var isExpanded = false

    var body: some View {
        GlassEffectContainer {
            // A floating control that grows into its expanded form.
            if isExpanded {
                ExpandedControls()
                    .glassEffect()
                    .glassEffectID("controls", in: animation)
            } else {
                CompactControl()
                    .glassEffect()
                    .glassEffectID("controls", in: animation)
            }
        }
        .animation(.smooth, value: isExpanded)
    }
}
```

### Requirements for Morphing

1. Both views must have the same `glassEffectID`
2. Use the same `@Namespace`
3. Wrap in `GlassEffectContainer`
4. Apply animation to the container or parent

### Unioning glass effects

Use `glassEffectUnion(id:namespace:)` when related glass views should render as one union while remaining separate views in the hierarchy. The ID is optional; use the same ID and namespace for views that belong to the union.

```swift
@Namespace private var glassNamespace

GlassEffectContainer(spacing: 8) {
    HStack(spacing: 8) {
        ActionButton()
            .glassEffect()
            .glassEffectUnion(id: "actions", namespace: glassNamespace)
        ShareButton()
            .glassEffect()
            .glassEffectUnion(id: "actions", namespace: glassNamespace)
    }
}
```

`glassEffectUnion(id:namespace:)` is available on iOS 26+, macOS 26+, tvOS 26+, and watchOS 26+; it is unavailable on visionOS.

## Modifier Order

**Critical**: Apply `glassEffect` after layout and visual modifiers:

```swift
// CORRECT order
Text("Label")
    .font(.headline)           // 1. Typography
    .foregroundStyle(.primary) // 2. Color
    .padding()                 // 3. Layout
    .glassEffect()             // 4. Glass effect LAST

// WRONG order - glass applied too early
Text("Label")
    .glassEffect()             // Wrong position
    .padding()
    .font(.headline)
```

## Complete Examples

### Toolbar with Glass Buttons

Use a system toolbar. The system draws the glass for each item. Do not add `glassEffect` to toolbar items.

```swift
struct EditorToolbar: View {
    var body: some View {
        NavigationStack {
            Color.clear
                .toolbar {
                    ToolbarItemGroup(placement: .topBarLeading) {
                        Button("Pencil", systemImage: "pencil") { }
                        Button("Eraser", systemImage: "eraser") { }
                    }
                    ToolbarSpacer(.flexible, placement: .topBarTrailing)
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("Share", systemImage: "square.and.arrow.up") { }
                    }
                }
        }
    }
}
```

### Floating Action Button

```swift
Button("Add", systemImage: "plus") { }
    .buttonStyle(.glassProminent)
```

### Content and Selection

Keep cards, list rows, and text blocks on the veil or the open page, not on glass. Use `Picker` with `.pickerStyle(.segmented)` for a segmented control.

## Design System Notes

### Toolbar Icons

In the new design, toolbar icons use **monochrome rendering** by default. The monochrome palette reduces visual noise and maintains legibility. Use `tint(_:)` only to convey meaning (e.g., a call to action), not for visual effect.

### Sheet Presentations

Partial-height sheets use a Liquid Glass background by default. If you previously used `presentationBackground(_:)` with a custom background, consider removing it to let the new material shine. Sheets can morph out of the glass controls that present them: mark the control (or its `ToolbarItem`) with `matchedTransitionSource(id:in:)` and apply `.navigationTransition(.zoom(sourceID:in:))` to the sheet content (see `toolbar-patterns.md`).

### Scroll Edge Effects

An automatic scroll edge effect blurs and fades content under system toolbars to keep controls legible. Remove any custom background-darkening effects behind bar items, as they will interfere.

> Source: "Build a SwiftUI app with the new design" (WWDC25, session 323)

## Best Practices

### Do

- Use `GlassEffectContainer` for grouped glass elements (glass cannot sample other glass)
- Apply glass after layout modifiers
- Use `.interactive()` only on tappable elements
- Set container spacing for the merge distance of glass shapes; it need not equal the layout spacing
- Keep glass on the control and navigation layer and on floating elements; keep content on the veil or the open page
- Keep glass shapes consistent within a feature
- Remove custom `presentationBackground(_:)` on sheets to use the default glass material

### Don't

- Apply glass to every element (use sparingly)
- Use `.interactive()` on static content
- Mix different corner radii arbitrarily
- Apply `glassEffect` to content, or to a view inside a system bar, a sheet, or another glass surface
- Build a toolbar or segmented control by hand when a system one fits
- Apply glass before padding/frame modifiers
- Nest `GlassEffectContainer` unnecessarily
- Add custom darkening backgrounds behind toolbars (conflicts with scroll edge effect)
- For toolbar grouping, customization, overflow, and minimization, see [toolbar-patterns.md](toolbar-patterns.md).

## Checklist

- [ ] No `#available` gate or fallback for Liquid Glass APIs (iOS 27.0 target)
- [ ] No `glassEffect` on content, inside system bars or sheets, or on glass
- [ ] `GlassEffectContainer` wraps grouped elements
- [ ] `.glassEffect()` applied after layout modifiers
- [ ] `.interactive()` only on user-interactable elements
- [ ] `glassEffectID` with `@Namespace` for morphing
- [ ] Consistent shapes and spacing across feature
- [ ] Container spacing checked by eye; it need not equal layout spacing
- [ ] Tint opacity used instead of non-existent `.prominent` for emphasis
