#if os(iOS)
    import SwiftUI
    import VeyrandiApplication

    /// The ways records come in without typing, and the automation that the person owns. Read connections to banks
    /// are not in the first release, so the page has no account row.
    struct NativeConnectionsPage: View {
        @Environment(\.nativePurchases) private var purchases

        var body: some View {
            Form {
                capture
                Section {
                    NavigationLink {
                        NativeShortcutsHub()
                    } label: {
                        Text.shell("Shortcuts and Siri")
                    }
                    .accessibilityIdentifier("native.settings.shortcuts")
                    if let api = NativePersonalAPIStore.standard {
                        NavigationLink {
                            NativePersonalAPIPage(store: api)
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
                    Text.shell("Delivery")
                }
            }
            .accessibilityIdentifier("native.connections")
            .navigationTitle(Text.shell("Connections")).toolbarTitleDisplayMode(.inline)
            .settingsSheetClose()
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
                    Text.shell("On")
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
