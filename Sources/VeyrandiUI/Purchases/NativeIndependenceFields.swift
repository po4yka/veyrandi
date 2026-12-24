#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativePublishedWithdrawalRate: Identifiable {
        let id: String
        let percent: ExactDecimal
        let source: LocalizedStringKey

        static var all: [Self] {
            [
                ("4", "Bengen 1994, United States data"),
                ("2.31", "Anarkulova et al. 2025, 38 developed countries, 5% chance of ruin"),
            ]
            .compactMap { rate, source in
                ExactDecimal(exactly: rate).map { Self(id: rate, percent: $0, source: source) }
            }
        }
    }

    struct NativePublishedWithdrawalRateRow: View {
        let rate: NativePublishedWithdrawalRate
        @Binding var text: String
        @Environment(\.locale) private var locale
        @Environment(\.dynamicTypeSize) private var textSize
        @ScaledMetric(relativeTo: .body) private var column: CGFloat = 64

        private var selected: Bool { NativeIndependenceDraft.percent(text, locale: locale) == rate.percent }

        var body: some View {
            let layout =
                textSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
                : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 12))
            Button {
                text = NativeIndependenceText.percent(rate.percent, locale: locale)
            } label: {
                HStack(spacing: 12) {
                    layout {
                        Text(verbatim: NativeIndependenceText.share(rate.percent, locale: locale))
                            .monospacedDigit().foregroundStyle(.tint)
                            .frame(minWidth: column, alignment: .leading)
                        Text.shell(rate.source).font(Font.allo(.subheadline)).foregroundStyle(Lumen.secondaryInk)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    Image(systemName: "checkmark").foregroundStyle(.tint).opacity(selected ? 1 : 0)
                        .accessibilityHidden(true)
                }
                .frame(minHeight: 44)
                .contentShape(.rect)
            }
            .foregroundStyle(Color.primary)
            .accessibilityAddTraits(selected ? .isSelected : [])
            .accessibilityIdentifier("native.independence.rate.\(rate.id)")
            .listRowInsets(.vertical, textSize.isAccessibilitySize ? nil : 8)
        }
    }

    struct NativeIndependenceField: View {
        let title: LocalizedStringKey
        var note: LocalizedStringKey?
        let unit: String?
        let id: String
        @Binding var text: String
        @FocusState.Binding var focus: String?
        @Environment(\.dynamicTypeSize) private var textSize
        @ScaledMetric(relativeTo: .body) private var room: CGFloat = 96

        var body: some View {
            let stacked = textSize.isAccessibilitySize
            let layout =
                stacked
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
                : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 12))
            layout {
                VStack(alignment: .leading, spacing: 4) {
                    Text.shell(title)
                    if let note {
                        Text.shell(note).font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                    }
                }
                .fixedSize(horizontal: false, vertical: true)
                .layoutPriority(1)
                .accessibilityHidden(true)
                HStack(alignment: .firstTextBaseline, spacing: unit == "%" ? 4 : 8) {
                    TextField(text: $text, prompt: Text.shell("Not set").foregroundStyle(Lumen.secondaryInk)) {
                        Text.shell(title)
                    }
                    .fieldKeyboard(.numbersAndPunctuation).autocorrectionDisabled()
                    .multilineTextAlignment(stacked ? .leading : .trailing)
                    .monospacedDigit()
                    .focused($focus, equals: id)
                    .accessibilityHint(note.map { Text.shell($0) } ?? Text(verbatim: ""))
                    .accessibilityIdentifier("native.independence.\(id)")
                    if let unit, !text.isEmpty {
                        Text(verbatim: unit).foregroundStyle(Lumen.secondaryInk)
                    }
                }
                .frame(minWidth: stacked ? nil : room)
            }
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            .overlay {
                if focus != id {
                    Button {
                        focus = id
                    } label: {
                        Color.clear.contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                    .accessibilityHidden(true)
                }
            }
            .listRowInsets(.vertical, stacked ? nil : note == nil ? 4 : 8)
            .lumenRowID(id)
        }
    }
#endif
