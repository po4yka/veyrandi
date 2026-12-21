#if os(iOS)
    import SwiftUI
    import VeyrandiPresentation

    struct LumenTileChange: Hashable, Sendable {
        enum Direction: Hashable, Sendable {
            case rising, falling, flat
        }

        enum Tone: Hashable, Sendable {
            case good
            case caution
            case neutral
        }

        let direction: Direction
        let tone: Tone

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

    struct LumenTileChangeGlyph: View {
        let change: LumenTileChange

        var body: some View {
            Image(systemName: change.symbol)
                .font(Font.allo(.footnote, weight: .medium))
                .foregroundStyle(change.color)
                .accessibilityHidden(true)
        }
    }

    struct LumenTileDelta: View {
        let value: String
        let spoken: String
        let change: LumenTileChange

        var body: some View {
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                LumenTileChangeGlyph(change: change)
                Text(verbatim: value)
                    .font(Font.allo(.subheadline, weight: .medium)).monospacedDigit()
                    .foregroundStyle(change.tone == .neutral ? Color.primary : change.color)
                    .lineLimit(1).minimumScaleFactor(0.7)
                    .accessibilityLabel(Text(verbatim: spoken))
            }
        }
    }
#endif
