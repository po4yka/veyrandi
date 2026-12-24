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
        @Environment(\.nativeDevicePreferences) private var preferences
        @Environment(\.dynamicTypeSize) private var textSize
        @State private var grants = 0

        private var delivers: Bool {
            preferences.value(Data.self, forKey: NativeSpreadsheetPage.folderKey)?.isEmpty == false
        }

        var body: some View {
            LumenForm {
                if !textSize.isAccessibilitySize { map }
                capture
                Section {
                    NavigationLink {
                        NativeShortcutsHub()
                    } label: {
                        NativeSettingsLinkLabel(title: "Shortcuts and Siri", symbol: "square.stack.3d.up") {}
                    }
                    .accessibilityIdentifier("native.settings.shortcuts")
                    if let api = personalAPI {
                        NavigationLink {
                            NativePersonalAPIPage(store: api, now: ledger.now)
                        } label: {
                            NativeSettingsLinkLabel(title: "Personal data API", symbol: "key") {
                                if grants > 0 { Text(grants, format: .number) } else { Text.shell("No tokens") }
                            }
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
                        NativeSettingsLinkLabel(title: "Spreadsheet destinations", symbol: "tablecells") {
                            Text.shell(delivers ? "Folder chosen" : "Not set")
                        }
                    }
                    .accessibilityIdentifier("native.connections.sheets")
                } header: {
                    Text(verbatim: Localizer(locale: locale)(key: "connections.delivery", "Delivery"))
                }
            }
            .accessibilityIdentifier("native.connections")
            .navigationTitle(Text.shell("Connections")).toolbarTitleDisplayMode(.inline)
            .onAppear {
                let now = ledger.now()
                grants = personalAPI?.grants().count { $0.revokedAt == nil && $0.expiresAt > now } ?? 0
            }
            .task { await purchases?.receiveWalletPayments() }
        }

        private var map: some View {
            let wallet = NativeWalletChannelStatus(captures: purchases?.book.captures ?? [])
            return Section {
                NativeChannelMap(
                    sources: [
                        .init(id: "wallet", symbol: "wave.3.right", isOpen: wallet.lastPayment != nil),
                        .init(id: "share", symbol: "square.and.arrow.up", isOpen: true),
                    ],
                    destinations: [
                        .init(id: "api", symbol: "key", isOpen: grants > 0),
                        .init(id: "sheets", symbol: "tablecells", isOpen: delivers),
                    ], waiting: wallet.waiting)
            }
        }

        private var capture: some View {
            Section {
                NavigationLink {
                    NativeSetupGuides.page(.wallet)
                } label: {
                    NativeSettingsLinkLabel(title: "Apple Pay", symbol: "wave.3.right") { walletStatus }
                }
                .accessibilityIdentifier("native.connections.wallet")
                NavigationLink {
                    NativeSetupGuides.page(.messages)
                } label: {
                    NativeSettingsLinkLabel(title: "Bank messages", symbol: "message") {}
                }
                .accessibilityIdentifier("native.connections.messages")
                NativeSettingsLinkLabel(title: "Share sheet", symbol: "square.and.arrow.up") { Text.shell("On") }
                    .accessibilityElement(children: .combine)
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
