import SwiftUI

/// The control points of a cubic timing curve, so a test can compare them.
struct MotionCurve: Equatable, Sendable {
    let firstX: Double, firstY: Double, secondX: Double, secondY: Double
    init(_ firstX: Double, _ firstY: Double, _ secondX: Double, _ secondY: Double) {
        self.firstX = firstX; self.firstY = firstY; self.secondX = secondX; self.secondY = secondY
    }
}

/// The motion tokens of DESIGN.md section 10. Every custom animation in VeyrandiUI reads its duration and curve here;
/// the values are review values until a device check changes them in this one place.
enum Motion {
    /// A readout or a content crossfade.
    static let fast = Duration.milliseconds(120)
    /// A fade, a menu, a show after hidden mode, the app lock cover.
    static let short = Duration.milliseconds(200)
    /// A travel or a frame change.
    static let medium = Duration.milliseconds(350)
    /// A sheet.
    static let long = Duration.milliseconds(450)
    /// The one crossfade left when Reduce Motion is on.
    static let reduced = Duration.milliseconds(100)
    /// The delay between the Over time columns when they rise.
    static let stagger = Duration.milliseconds(18)
    /// The scale a menu grows from.
    static let menuFrom = 0.92

    /// Every move without overshoot.
    static let settleCurve = MotionCurve(0.22, 0.61, 0.36, 1)
    /// A selection indicator and the goal-reached moment only (owner decision 2026-10-04).
    static let selectBounce = 0.1

    static func seconds(_ duration: Duration) -> Double {
        let parts = duration.components
        return Double(parts.seconds) + Double(parts.attoseconds) / 1e18
    }

    /// A move that settles with no overshoot.
    static func settle(_ duration: Duration = medium) -> Animation {
        .timingCurve(
            settleCurve.firstX, settleCurve.firstY, settleCurve.secondX, settleCurve.secondY,
            duration: seconds(duration))
    }

    /// A fade on the short duration.
    static let fade = Animation.easeInOut(duration: seconds(short))

    /// A selection indicator: the small bounce on the medium duration.
    static let select = Animation.spring(duration: seconds(medium), bounce: selectBounce)

    /// The color change of the Lumen light when the state of the month changes
    /// (docs/design/overview-visual-foundation.md).
    static let lumenDuration = Duration.milliseconds(900)
    static let lumen = settle(lumenDuration)

    /// A keyframe spring with no overshoot: a beat of a signature moment (the Overview hero month change).
    static func calmSpring(_ duration: Duration = medium) -> Spring {
        Spring(duration: seconds(duration), bounce: 0)
    }
}
