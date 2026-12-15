import SwiftUI
import VeyrandiPresentation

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
    @State private var amountsHidden = false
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
        WindowGroup("Veyrandi", id: "book") {
            MacLedgerWindow(ledger: ledger, hidden: $hidden, mask: $amountsHidden)
                .environment(\.amountsHidden, amountsHidden)
                .tint(Color("ShellTint", bundle: .presentation))
                .frame(minWidth: 720, minHeight: 510)
        }
        .defaultSize(width: 1180, height: 760)
        .commands { MacBookCommands(hidden: $hidden, amountsHidden: $amountsHidden) }
    }
}

struct MacBookCommands: Commands {
    @Binding var hidden: Bool
    @Binding var amountsHidden: Bool
    @Environment(\.openWindow) private var openWindow
    @FocusedValue(\.macExpenseEntry) private var entry
    @FocusedValue(\.macNavigation) private var page
    @FocusedValue(\.macInspector) private var inspector
    @FocusedValue(\.macEdit) private var edit
    @FocusedValue(\.macSelection) private var selection
    @FocusedValue(\.macSearch) private var search

    var body: some Commands {
        CommandGroup(replacing: .newItem) {
            Button(entry?.wrappedValue == true ? LocalizedStringKey("Resume record") : "Add") {
                entry?.wrappedValue = true
            }
            .keyboardShortcut("n").disabled(entry == nil)
            Button("New Veyrandi Window") { openWindow(id: "book") }
                .keyboardShortcut("n", modifiers: [.option, .command])
        }
        CommandGroup(after: .importExport) {
            Button("Export records…") { selection?.wrappedValue = .export }
                .keyboardShortcut("e", modifiers: [.command, .shift]).disabled(selection == nil)
        }
        CommandGroup(after: .pasteboard) {
            Button("Edit record") { edit?.wrappedValue = true }.keyboardShortcut("e").disabled(edit == nil)
            Button("Change records…") { selection?.wrappedValue = .change }.disabled(selection == nil)
            Button("Move to Trash") { selection?.wrappedValue = .trash }
                .keyboardShortcut(.delete).disabled(selection == nil)
            Button("Search") { search?.wrappedValue = true }.keyboardShortcut("f").disabled(search == nil)
        }
        CommandMenu("Go to") {
            Group {
                Button("Overview") { page?.wrappedValue = .overview }.keyboardShortcut("1")
                Button("Transactions") { page?.wrappedValue = .transactions }.keyboardShortcut("2")
                Button("Review") { page?.wrappedValue = .review }.keyboardShortcut("6")
            }.disabled(page == nil)
        }
        CommandGroup(after: .sidebar) {
            Button("Inspector") { inspector?.wrappedValue.toggle() }
                .keyboardShortcut("i", modifiers: [.command, .option]).disabled(inspector == nil)
            Button(amountsHidden ? LocalizedStringKey("Show amounts") : "Hide amounts") { amountsHidden.toggle() }
                .keyboardShortcut("a", modifiers: [.command, .shift]).disabled(hidden)
            Button("Hide book") { hidden = true }
                .keyboardShortcut("l", modifiers: [.command, .shift]).disabled(hidden)
        }
    }
}

extension FocusedValues {
    @Entry var macSelection: Binding<MacSelectionCommand?>?
    @Entry var macExpenseEntry: Binding<Bool>?
    @Entry var macNavigation: Binding<MacPage>?
    @Entry var macInspector: Binding<Bool>?
    @Entry var macEdit: Binding<Bool>?
    @Entry var macSearch: Binding<Bool>?
}
