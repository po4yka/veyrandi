#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiPresentation

    struct NativeAILimitPage: View {
        let session: NativeAISettingsSession
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @Environment(\.dismiss) private var dismiss
        @State private var text = ""
        @FocusState private var focused: Bool
        @State private var replacement = NativeRetainedNameInput()
        @State private var loaded = false

        private var dollars: NativeAIDollars { .init(hidden: hidden, locale: locale) }

        private var separator: String { locale.decimalSeparator ?? "." }

        private var value: Decimal? { NativeAILimit.parse(text) }

        private var limit: Binding<String> {
            Binding(
                get: { replacement.text(text, hidden: hidden, focused: focused) },
                set: { value in
                    if let updated = replacement.replace(value, hidden: hidden, focused: focused) { text = updated }
                })
        }

        var body: some View {
            LumenForm {
                Section {
                    LabeledContent {
                        TextField(text: limit) {
                            Text.shell(hidden && !text.isEmpty ? "Hidden value; enter a replacement" : "No limit")
                                .foregroundStyle(Lumen.secondaryInk)
                        }
                        .keyboardType(.numbersAndPunctuation).focused($focused).multilineTextAlignment(.trailing)
                        .accessibilityIdentifier("native.ai.limit.field")
                    } label: {
                        Text.shell("Limit in US dollars")
                    }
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
                        on this device and refuses a request over the limit. A request without a known charge counts \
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
                    .buttonStyle(.actionCapsule)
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
            .onChange(of: focused) { replacement.reset() }
            .onChange(of: hidden) {
                focused = false; replacement.reset()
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
