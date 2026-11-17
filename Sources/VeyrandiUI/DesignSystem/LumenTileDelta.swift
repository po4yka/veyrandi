#if os(iOS)
    import SwiftUI

    /// The direction and the meaning of a change on a tile. The arrow gives the direction and the color gives the
    /// meaning, so the sign of a change never depends on color only.
    struct LumenTileChange: Hashable, Sendable {
        enum Direction: Hashable, Sendable {
            case rising, falling, flat
        }

        enum Tone: Hashable, Sendable {
            /// The change helps: income green.
            case good
            /// The change needs a look: the warning color. An overspend only uses the negative color, so a change
            /// never does.
            case caution
            /// No judgment: secondary ink.
            case neutral
        }

        let direction: Direction
        let tone: Tone

        /// A change where up is good (net worth, cash flow) or where down is good (spending, debt).
        init(negative: Bool, zero: Bool, upIsGood: Bool) {
            direction = zero ? .flat : negative ? .falling : .rising
            tone = zero ? .neutral : (negative != upIsGood) ? .good : .caution
        }

        var symbol: String {
            switch direction {
            case .rising: "arrow.up.right"
            case .falling: "arrow.down.right"
            case .flat: "equal"
            }
        }

        var color: Color {
            switch tone {
            case .good: Lumen.income
            case .caution: Lumen.warning
            case .neutral: Lumen.secondaryInk
            }
        }
    }

    /// The arrow of a change. It is decorative to VoiceOver: the text beside it says the direction or the sign.
    struct LumenTileChangeGlyph: View {
        let change: LumenTileChange

        var body: some View {
            Image(systemName: change.symbol)
                .font(.caption2.weight(.bold))
                .foregroundStyle(change.color)
                .accessibilityHidden(true)
        }
    }

    /// A change as an arrow and a signed amount in the color of its meaning. `value` is the shown text and `spoken`
    /// is the VoiceOver form. The value scales down before it truncates.
    struct LumenTileDelta: View {
        let value: String
        let spoken: String
        let change: LumenTileChange

        var body: some View {
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                LumenTileChangeGlyph(change: change)
                Text(verbatim: value)
                    .font(.subheadline.weight(.semibold)).monospacedDigit()
                    .foregroundStyle(change.tone == .neutral ? Color.primary : change.color)
                    .lineLimit(1).minimumScaleFactor(0.7)
                    .accessibilityLabel(Text(verbatim: spoken))
            }
        }
    }
#endif
