package import SwiftUI

package enum NativeChartStyle {
    package static let guideDash: [CGFloat] = [1, 3]
    package static func trackOpacity(_ scheme: ColorScheme) -> Double {
        scheme == .dark ? 0.14 : 0.08
    }

    package static let segmentGap: CGFloat = 2
    package static let earlierLineWidth: CGFloat = 2
    package static let currentLineWidth: CGFloat = 2.5
    package static let endDotDiameter: CGFloat = 8
    package static let markDiameter: CGFloat = 5
    package static let selectedDotDiameter: CGFloat = 13
    package static let ruleWidth: CGFloat = 1
    package static let columnWidth: CGFloat = 4
    package static let dash = LumenThreadPaint.dash
    package static let plannedBaseOpacity = 0.08
    package static let plannedStripeOpacity = 0.32
    package static let outlineOpacity = 0.8
    package static let guideOpacity = 0.55
    package static let dimOpacity = 0.35
}
