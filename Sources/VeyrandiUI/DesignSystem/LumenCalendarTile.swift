#if os(iOS)
    import SwiftUI
    import VeyrandiCore
    import VeyrandiPresentation

    enum LumenCalendarTileMetrics {
        static let shape = RoundedRectangle(cornerRadius: 16, style: .continuous)
        static let minimumWidth: CGFloat = 7 * 44 + 6 * 3
        static let maximumWidth: CGFloat = 7 * 64 + 6 * 6

        static func gap(width: CGFloat) -> CGFloat {
            if width < 7 * 44 + 6 * 4 { return 3 }
            return width >= 7 * 50 + 6 * 6 ? 6 : 4
        }
    }

    enum LumenWeekday {
        nonisolated static func names(firstWeekday: Int, locale: Locale, abbreviated: Bool = false) -> [String] {
            var calendar = Calendar(identifier: .gregorian)
            calendar.locale = locale
            let names =
                abbreviated
                ? calendar.shortStandaloneWeekdaySymbols.map {
                    locale.language.languageCode?.identifier == "hi"
                        ? $0 : String($0.prefix(2)).capitalized(with: locale)
                }
                : calendar.veryShortStandaloneWeekdaySymbols
            return (0..<7).map { names[(firstWeekday - 1 + $0) % 7] }
        }

        nonisolated static func spokenNames(firstWeekday: Int, locale: Locale) -> [String] {
            var calendar = Calendar(identifier: .gregorian)
            calendar.locale = locale
            return (0..<7).map { calendar.standaloneWeekdaySymbols[(firstWeekday - 1 + $0) % 7] }
        }
    }

    struct LumenCalendarTile<Mark: View>: View {
        let date: FinancialDate
        let today: Bool
        let selected: Bool
        let indicator: Namespace.ID?
        var enabled = true
        var category: AnyShapeStyle?
        var compact: CGFloat = 0
        @ViewBuilder let mark: (CGFloat) -> Mark
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.colorSchemeContrast) private var contrast
        @Environment(\.nativePalette) private var palette
        @ScaledMetric(relativeTo: .footnote) private var line: CGFloat = 16

        private let shape = LumenCalendarTileMetrics.shape

        var body: some View {
            let height = 60 - 10 * compact
            let edge = 6 - 2 * compact
            let diameter = min(24 - 6 * compact, height - 2 * edge - 4 - max(19, line))
            VStack(spacing: 4) {
                Color.clear
                    .overlay { mark(max(14, diameter)) }
                    .padding(.horizontal, 4)
                LumenCalendarNumber(
                    date, today: today, selected: selected, enabled: enabled, onTint: ShellTint.ink(for: palette)
                )
                .frame(maxWidth: .infinity, alignment: .trailing)
                .padding(.trailing, 8)
            }
            .transaction { $0.animation = nil }
            .padding(.vertical, edge)
            .frame(maxWidth: .infinity)
            .frame(height: height)
            .background {
                if enabled {
                    shape.fill(category ?? AnyShapeStyle(.fill.tertiary))
                        .opacity(contrast == .increased ? 1 : 0.72)
                }
            }
            .overlay {
                if selected {
                    let outline = shape.fill(.primary.opacity(0.045))
                        .overlay {
                            shape.strokeBorder(
                                .primary.opacity(contrast == .increased ? 1 : 0.72),
                                lineWidth: contrast == .increased ? 2 : 1.5)
                        }
                    if let indicator, !reduceMotion {
                        outline.matchedGeometryEffect(id: "day", in: indicator, properties: .position)
                            .transition(.identity)
                    } else {
                        outline
                    }
                }
            }
            .contentShape(.rect)
        }
    }

    struct LumenCalendarPress: ButtonStyle {
        var stacked = false
        @Environment(\.accessibilityReduceMotion) private var reduceMotion

        func makeBody(configuration: Configuration) -> some View {
            configuration.label
                .background {
                    LumenCalendarTileMetrics.shape
                        .fill(.primary.opacity(configuration.isPressed ? 0.08 : 0))
                }
                .scaleEffect(configuration.isPressed && !reduceMotion && !stacked ? 0.97 : 1)
                .animation(reduceMotion ? nil : Motion.settle(Motion.fast), value: configuration.isPressed)
        }
    }
#endif
