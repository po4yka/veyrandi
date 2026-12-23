#if os(iOS)
    import SwiftUI

    extension NativeEasternEuropeBrush {
        func turned(_ degrees: Double, _ pivot: (Double, Double)) -> Self {
            var copy = context
            copy.translateBy(x: pivot.0, y: pivot.1)
            copy.rotate(by: .degrees(degrees))
            copy.translateBy(x: -pivot.0, y: -pivot.1)
            return Self(copy, ink)
        }

        func ogee(_ color: Color, _ center: Double, _ base: Double, _ width: Double, _ height: Double) {
            let half = width / 2, spring = base - height + width * 0.6
            let left = Self.arc(
                CGPoint(x: center + half * 0.3, y: spring), CGSize(width: half * 1.3, height: width * 0.62), from: 180,
                to: 103)
            let right = left.reversed().map { (2 * center - $0.0, $0.1) }
            shape(color, [(center - half, base)] + left + right + [(center + half, base)])
        }
    }
#endif
