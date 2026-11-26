import SwiftUI

@main
struct VeyrandiMacApp: App {
    @FocusedValue(\.macExpenseEntry) private var expenseEntry
    @State private var ledger = MacLedger()
    @AppStorage(Self.privacyKey) private var hidden = false

    private static var privacyKey: String {
        #if DEBUG
            let book = ProcessInfo.processInfo.environment["VEYRANDI_MAC_TEST_BOOK"]
            if let book, let id = UUID(uuidString: book) {
                return "macBookHidden-" + id.uuidString
            }
        #endif
        return "macBookHidden"
    }

    var body: some Scene {
        WindowGroup("Veyrandi") {
            MacLedgerWindow(ledger: ledger, hidden: $hidden)
                .frame(minWidth: 640, minHeight: 420)
        }
        .defaultSize(width: 860, height: 540)
        .commands {
            CommandGroup(after: .newItem) {
                Button("New expense") { expenseEntry?.wrappedValue = true }
                    .keyboardShortcut("n", modifiers: [.command, .shift])
                    .disabled(expenseEntry == nil)
            }
        }
    }
}

extension FocusedValues {
    @Entry var macExpenseEntry: Binding<Bool>?
}
