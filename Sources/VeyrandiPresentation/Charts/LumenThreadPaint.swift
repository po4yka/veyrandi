package import SwiftUI

package struct LumenThreadPaint: Equatable, Sendable {
    package static let line: CGFloat = 1.4
    package static let glowBlur: CGFloat = 8

    package var ink: Color
    package let tint: Color
    package let dark: Bool
    package let plain: Bool
    package let line: CGFloat

    package init(ink: Color = .primary, tint: Color, dark: Bool, plain: Bool, line: CGFloat) {
        self.ink = ink
        self.tint = tint
        self.dark = dark
        self.plain = plain
        self.line = line
    }

    package static let dash: [CGFloat] = [4, 4]
    package var dim: Double { plain ? 0.7 : 0.4 }
    package var glowWeight: CGFloat { line * 2.6 }
    package var runWeight: CGFloat { line + 0.7 }
    package var headSide: CGFloat { weight() * 2.6 }

    package func weight(lit: Bool = false) -> CGFloat {
        (line + (lit ? 0.2 : 0)) + (plain ? 0.5 : 0)
    }

    package func style(lit: Bool = false) -> StrokeStyle {
        StrokeStyle(lineWidth: weight(lit: lit), lineCap: .round, lineJoin: .round)
    }

}
