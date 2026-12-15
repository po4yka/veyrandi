import SwiftUI

@main
enum VeyrandiMacMain {
    @MainActor static func main() {
        NativeFailureLogSink.install()
        let arguments = Array(CommandLine.arguments.dropFirst())
        #if DEBUG
            if arguments.contains(BookWindowPrototypeApp.argument) { return BookWindowPrototypeApp.main() }
        #endif
        guard let command = arguments.first, command == "mcp" || command == "register-agent" else {
            return VeyrandiMacApp.main()
        }
        Task { @concurrent in
            if command == "register-agent" { exit(MacAgentMode.register()) }
            await MacAgentMode.run(arguments: Array(arguments.dropFirst()))
            exit(0)
        }
        dispatchMain()
    }
}

struct VeyrandiMacApp: App {
    @FocusedValue(\.macExpenseEntry) private var expenseEntry
    @State private var ledger = MacLedger()
    @State private var rates = MacCurrencyRates()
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
                .task(id: ledger.agentRoot) { await rates.refresh(root: ledger.agentRoot) }
                .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
                    Task { await rates.refresh(root: ledger.agentRoot) }
                }
        }
        .defaultSize(width: 860, height: 540)
        .commands {
            CommandGroup(after: .newItem) {
                Button(expenseEntry?.wrappedValue == true ? LocalizedStringKey("Resume expense") : "New expense") {
                    expenseEntry?.wrappedValue = true
                }
                .keyboardShortcut("n", modifiers: [.command, .shift])
                .disabled(expenseEntry == nil)
            }
        }
        Settings { MacCurrencySettings(rates: rates) }
    }
}

extension FocusedValues {
    @Entry var macExpenseEntry: Binding<Bool>?
}
