#if os(iOS)
    import SwiftUI
    import VeyrandiPresentation

    struct NativeTimeExchangeFields: View {
        enum Field: String {
            case amount
            case minutes
        }

        @Binding var amount: String
        @Binding var minutes: String
        let focus: FocusState<Field?>.Binding
        let exchange: NativeTimeExchange?
        @Environment(\.locale) private var locale
        @Environment(\.dynamicTypeSize) private var textSize

        var body: some View {
            let large = textSize.isAccessibilitySize
            let layout = large ? AnyLayout(VStackLayout(spacing: 12)) : AnyLayout(HStackLayout(spacing: 16))
            layout {
                field("Amount", $amount, .amount, exchange.map { LocalizedMoneyInput.text($0.money, locale: locale) })
                if !large {
                    Image(systemName: "arrow.left.arrow.right").font(Font.allo(.footnote))
                        .foregroundStyle(Lumen.secondaryInk).accessibilityHidden(true)
                }
                field("Minutes", $minutes, .minutes, exchange?.minutes(locale: locale))
            }
        }

        private func prompt(_ shown: String?) -> String {
            let empty = amount.isEmpty && minutes.isEmpty
            return empty ? 0.formatted(.number.locale(locale)) : shown ?? "—"
        }

        private func field(
            _ title: LocalizedStringKey, _ text: Binding<String>, _ field: Field, _ shown: String?
        ) -> some View {
            VStack(alignment: .leading, spacing: 0) {
                Text.shell(title).font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                    .accessibilityHidden(true)
                TextField(text: text, prompt: Text(verbatim: prompt(shown)).foregroundStyle(Lumen.secondaryInk)) {
                    Text.shell(title)
                }
                .keyboardType(.decimalPad).focused(focus, equals: field)
                .font(Font.allo(.title3)).monospacedDigit()
                .frame(minHeight: 44)
                .accessibilityLabel(Text.shell(title))
                .accessibilityIdentifier("native.timeRate." + field.rawValue)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
#endif
