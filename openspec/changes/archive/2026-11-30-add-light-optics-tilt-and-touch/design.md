# Design

## Context

The DEBUG gallery has the two responses: `LumenOpticsResponses` holds the tilt (from gravity, with a rest pose that follows the device in about 4 seconds and a One Euro filter) and the last touch, and the shaders take them as `motion` and `touch`. `App/NativeLightOpticsMotion.swift` reads Core Motion in the App target, because `VeyrandiUI` cannot import it. On the Overview root the responses object exists with no motion reader and no touch input.

## Goals / Non-Goals

**Goals:**

- The tilt and the touch of the gallery on the Overview root, with the values of the gallery.
- The sensor runs only while the light moves.
- A scroll, a button, and a chart gesture work as before.

**Non-Goals:**

- A Settings switch for the responses. Reduce Motion is the switch.
- A response of the hero threads, and the responses in a regular width.
- A higher draw rate for the light.

## Decisions

- **The App target owns Core Motion.** `NativeLightOpticsMotion` leaves the DEBUG condition, and `NativeAppView` puts one reader in the environment (`lumenOpticsMotion`). The page of the light optics gives it to its responses object and starts it when the optics are active and the loop runs; it stops it in each other state and when the page leaves. The reader keeps one samples closure for each responses object and stops Core Motion when the last one stops, so one page cannot stop the tilt of another page.
- **The ring comes from a short hold.** The card modifier adds a system long press recognizer of 0.12 seconds with a limit of 10 pt of movement (`UILongPressGestureRecognizer` through `UIGestureRecognizerRepresentable`), which works together with each other recognizer and gives the point when the hold starts. The first build used a SwiftUI long press together with a drag gesture with no minimum distance; that pair sent the ring when the finger went down, and it stopped a scroll that started on a card. A scroll that starts on a card moves farther than the limit before the time ends, so it sends nothing, and the action of a button in the card still runs. The first build sent the ring when a tap ended; a card that opens a page then leaves the screen before the ring shows, so the ring starts under the finger. The gallery keeps its touch-down gesture and its haptic.
- **No haptic.** Section 10 gives a tap only its native feedback.
- **Memory only.** The reader gives gravity to a closure on the main actor; the responses object keeps two filtered angles. Nothing writes them.

## Risks / Trade-offs

- The light draws 30 times in a second, so a fast tilt moves the light in steps. The filter and the small distance hold the steps small; the owner checks this on the device, because a Simulator has no motion.
- The band of a tilt adds one read of the light for each card pixel while the device is tilted, so a scroll with a tilt costs more than a scroll at rest.
- The sensor uses energy while the Overview root is on screen. Low Power Mode stops it.
