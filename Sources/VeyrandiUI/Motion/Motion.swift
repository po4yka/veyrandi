import SwiftUI

struct MotionCurve: Equatable, Sendable {
    let firstX: Double, firstY: Double, secondX: Double, secondY: Double
    init(_ firstX: Double, _ firstY: Double, _ secondX: Double, _ secondY: Double) {
        self.firstX = firstX; self.firstY = firstY; self.secondX = secondX; self.secondY = secondY
    }
}

enum Motion {
    static let fast = Duration.milliseconds(120)
    static let short = Duration.milliseconds(200)
    static let medium = Duration.milliseconds(350)
    static let long = Duration.milliseconds(450)
    static let reduced = Duration.milliseconds(100)
    static let stagger = Duration.milliseconds(18)
    static let menuFrom = 0.92

    static let settleCurve = MotionCurve(0.22, 0.61, 0.36, 1)
    static let selectBounce = 0.1

    static func seconds(_ duration: Duration) -> Double {
        let parts = duration.components
        return Double(parts.seconds) + Double(parts.attoseconds) / 1e18
    }

    static func settle(_ duration: Duration = medium) -> Animation {
        .timingCurve(
            settleCurve.firstX, settleCurve.firstY, settleCurve.secondX, settleCurve.secondY,
            duration: seconds(duration))
    }

    static let fade = Animation.easeInOut(duration: seconds(short))

    static let select = Animation.spring(duration: seconds(medium), bounce: selectBounce)

    static let lumenDuration = Duration.milliseconds(900)
    static let lumen: Animation = {
        #if DEBUG && os(iOS)
            if let slow = LumenLaunchArgument.double("overview-probe-slow") { return settle(lumenDuration * slow) }
        #endif
        return settle(lumenDuration)
    }()

    static let unitCurve = UnitCurve.bezier(
        startControlPoint: UnitPoint(x: settleCurve.firstX, y: settleCurve.firstY),
        endControlPoint: UnitPoint(x: settleCurve.secondX, y: settleCurve.secondY))

    static func phase(_ progress: Double, in window: ClosedRange<Double> = 0...1) -> Double {
        let width = window.upperBound - window.lowerBound
        guard width > 0 else { return progress >= window.upperBound ? 1 : 0 }
        let part = min(max((progress - window.lowerBound) / width, 0), 1)
        return part * part * (3 - 2 * part)
    }

    static func settleTime(reaching progress: Double) -> Double {
        unitCurve.inverse.value(at: min(max(progress, 0), 1))
    }

    static func calmSpring(_ duration: Duration = medium) -> Spring {
        Spring(duration: seconds(duration), bounce: 0)
    }
}

#if canImport(UIKit)
    import UIKit

    extension Motion {
        @MainActor
        static func fadeOutAnimator(duration: TimeInterval, _ animations: @escaping () -> Void)
            -> UIViewPropertyAnimator
        {
            UIViewPropertyAnimator(duration: duration, curve: .easeOut, animations: animations)
        }
    }
#endif
