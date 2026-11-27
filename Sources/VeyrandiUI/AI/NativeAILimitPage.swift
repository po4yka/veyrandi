#if os(iOS)
    import SwiftUI
    import VeyrandiApplication

    struct NativeAILimitPage: View {
        let session: NativeAISettingsSession
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @Environment(\.dismiss) private var dismiss
        @State private var text = ""
        @State private var loaded = false

        private var dollars: NativeAIDollars { .init(hidden: hidden, locale: locale) }

        private var separator: String { locale.decimalSeparator ?? "." }

        private var value: Decimal? { NativeAILimit.parse(text) }

        var body: some View {
            LumenForm {
                Section {
                    TextField(text: $text, prompt: Text.shell("No limit").foregroundStyle(Lumen.secondaryInk)) {
                        Text.shell("Limit in US dollars")
                    }
                    .keyboardType(.decimalPad)
                    .accessibilityIdentifier("native.ai.limit.field")
                    LabeledContent {
                        Text(verbatim: dollars(session.monthSpentUSD)).foregroundStyle(Lumen.secondaryInk)
                    } label: {
                        Text.shell("Counted this month")
                    }
                    .accessibilityIdentifier("native.ai.limit.spent")
                } footer: {
                    Text.shell(
                        """
                        Before each cloud request, Veyrandi adds its highest possible charge to this month's charges \
                        on this iPhone and refuses a request over the limit. A request without a known charge counts \
                        at its highest possible charge.
                        """
                    )
                }
                if session.preferences.monthlyLimitUSD != nil {
                    Button(role: .destructive) {
                        Task { if await session.setMonthlyLimit(nil) { dismiss() } }
                    } label: {
                        Text.shell("Remove the limit")
                    }
                    .accessibilityIdentifier("native.ai.limit.remove")
                }
            }
            .navigationTitle(Text.shell("Monthly limit"))
            .toolbarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button {
                        Task { if await session.setMonthlyLimit(value) { dismiss() } }
                    } label: {
                        Text.shell("Save")
                    }
                    .disabled(value == nil)
                    .accessibilityIdentifier("native.ai.limit.save")
                }
            }
            .task { await session.refreshAllUsage() }
            .onAppear {
                guard !loaded else { return }
                loaded = true
                let stored = session.preferences.monthlyLimitUSD
                text = stored.map { NativeAILimit.text($0, decimalSeparator: separator) } ?? ""
            }
        }
    }
#endif
