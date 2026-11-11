#if os(iOS)
    import AppIntents
    import SwiftUI

    /// The actions that the app really gives to Shortcuts and Siri. The system owns installed shortcuts and their
    /// runs, so this page shows no install state and no run history.
    struct NativeShortcutsHub: View {
        private struct Action: Identifiable {
            let title: LocalizedStringKey
            let symbol: String
            var id: String { symbol }
        }

        private static let record = [
            Action(title: "Record expense", symbol: "minus.circle"),
            Action(title: "Record income", symbol: "plus.circle"),
            Action(title: "Record transfer", symbol: "arrow.left.arrow.right.circle"),
            Action(title: "Record a Wallet payment", symbol: "wallet.pass"),
            Action(title: "Capture a bank message", symbol: "message"),
        ]
        private static let find = [
            Action(title: "Find finance items", symbol: "magnifyingglass"),
            Action(title: "Budget left", symbol: "chart.pie"),
            Action(title: "Category spending", symbol: "cart"),
            Action(title: "Subscription count", symbol: "repeat"),
        ]
        private static let data = [
            Action(title: "Export records", symbol: "square.and.arrow.up"),
            Action(title: "Read records with a token", symbol: "key"),
            Action(title: "Add an expense with a token", symbol: "key.horizontal"),
        ]

        var body: some View {
            Form {
                Section {
                    ForEach(Self.record) { row($0) }
                } header: {
                    Text.shell("Record")
                } footer: {
                    Text.shell("You review and save each record. The app lock closes expense, income, and transfer.")
                }
                Section {
                    ForEach(Self.find) { row($0) }
                } header: {
                    Text.shell("Find")
                } footer: {
                    Text.shell("Hidden amounts stay hidden. The app lock closes these actions.")
                }
                Section {
                    ForEach(Self.data) { row($0) }
                } header: {
                    Text.shell("Data")
                } footer: {
                    VStack(alignment: .leading, spacing: 4) {
                        Text.shell("Export records asks for Face ID or the passcode.")
                        Text.shell("The token actions need a token from Personal data API.")
                    }
                }
                Section {
                    ShortcutsLink().frame(maxWidth: .infinity)
                        .accessibilityIdentifier("native.settings.shortcuts.open")
                }
                .listRowBackground(Color.clear)
            }
            .accessibilityIdentifier("native.settings.shortcuts.hub")
            .navigationTitle(Text.shell("Shortcuts and Siri"))
            .toolbarTitleDisplayMode(.inline)
            .settingsSheetClose()
        }

        private func row(_ action: Action) -> some View {
            Label {
                Text.shell(action.title)
            } icon: {
                Image(systemName: action.symbol)
            }
        }
    }
#endif
