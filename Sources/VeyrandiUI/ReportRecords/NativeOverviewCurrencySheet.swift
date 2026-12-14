#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeOverviewCurrencySheet: View {
        let addRate: Bool
        var sources: [String] = []
        @Environment(\.nativeCurrencySession) private var currency
        @Environment(\.locale) private var locale
        @Environment(\.dismiss) private var dismiss
        @State private var editor: NativeManualRateEditorSelection?
        @State private var initialized = false
        var body: some View {
            NavigationStack {
                LumenForm { NativeCurrencySettings(onEdit: { editor = $0 }) }
                    .navigationTitle(Text.shell("Currency and rates"))
                    .toolbar {
                        ToolbarItem(placement: .confirmationAction) {
                            Button {
                                dismiss()
                            } label: {
                                Text.shell("Done")
                            }
                        }
                    }
            }
            .sheet(item: $editor) { selection in
                if let currency {
                    NativeCurrencyRateEditor(session: currency, selection: selection, inputLocale: locale)
                }
            }
            .task {
                if !initialized {
                    initialized = true
                    if addRate {
                        editor = .init(sources: sources, target: currency?.value?.reportingCurrency?.code)
                    }
                }
            }
        }
    }
#endif
