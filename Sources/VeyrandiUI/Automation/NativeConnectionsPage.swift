#if os(iOS)
    public import SwiftUI
    public import VeyrandiApplication
    import VeyrandiPresentation

    extension EnvironmentValues {
        @Entry public var nativePersonalAPIStore: NativePersonalAPIStore?
    }

    struct NativeConnectionsPage: View {
        @Environment(\.locale) private var locale
        @Environment(\.nativePurchases) private var purchases
        @Environment(\.nativePersonalAPIStore) private var personalAPI
        @Environment(NativeLedgerSession.self) private var ledger

        var body: some View {
            LumenForm {
                capture
                Section {
                    NavigationLink {
                        NativeShortcutsHub()
                    } label: {
                        Text.shell("Shortcuts and Siri")
                    }
                    .accessibilityIdentifier("native.settings.shortcuts")
                    if let api = personalAPI {
                        NavigationLink {
                            NativePersonalAPIPage(store: api, now: ledger.now)
                        } label: {
                            Text.shell("Personal data API")
                        }
                        .accessibilityIdentifier("native.connections.api")
                    }
                } header: {
                    Text.shell("Automation")
                }
                Section {
                    NavigationLink {
                        NativeSpreadsheetPage()
                    } label: {
                        Text.shell("Spreadsheet destinations")
                    }
                    .accessibilityIdentifier("native.connections.sheets")
                } header: {
                    Text(verbatim: Localizer(locale: locale)(key: "connections.delivery", "Delivery"))
                }
            }
            .accessibilityIdentifier("native.connections")
            .navigationTitle(Text.shell("Connections")).toolbarTitleDisplayMode(.inline)
            .task { await purchases?.receiveWalletPayments() }
        }

        private var capture: some View {
            Section {
                NavigationLink {
                    NativeSetupGuides.page(.wallet)
                } label: {
                    LabeledContent {
                        walletStatus
                    } label: {
                        Text.shell("Apple Pay")
                    }
                }
                .accessibilityIdentifier("native.connections.wallet")
                NavigationLink {
                    NativeSetupGuides.page(.messages)
                } label: {
                    Text.shell("Bank messages")
                }
                .accessibilityIdentifier("native.connections.messages")
                LabeledContent {
                    Text.shell("On").foregroundStyle(Lumen.secondaryInk)
                } label: {
                    Text.shell("Share sheet")
                }
                .accessibilityIdentifier("native.connections.share")
            } header: {
                Text.shell("Capture")
            } footer: {
                Text.shell("Share text with Veyrandi from another app. It waits as a draft until you review it.")
            }
        }

        @ViewBuilder private var walletStatus: some View {
            let status = NativeWalletChannelStatus(captures: purchases?.book.captures ?? [])
            if status.waiting > 0 {
                Text.shell("\(status.waiting) to review")
            } else if let last = status.lastPayment {
                Text.shell("Last \(last, format: .dateTime.day().month())")
            } else {
                Text.shell("No payments yet")
            }
        }
    }
#endif
