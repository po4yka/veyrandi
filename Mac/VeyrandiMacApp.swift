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
    @State private var timeDisplay = MacTimeDisplay()
    @AppStorage(Self.setting("macBookHidden")) private var hidden = false

    @AppStorage(Self.setting("macMenuSummary")) private var menuSummary = false

    static func setting(_ key: String) -> String {
        #if DEBUG
            let book = ProcessInfo.processInfo.environment["VEYRANDI_MAC_TEST_BOOK"]
            if let book, let id = UUID(uuidString: book) {
                return key + "-" + id.uuidString
            }
        #endif
        return key
    }

    var body: some Scene {
        WindowGroup("Veyrandi", id: "book") {
            MacLedgerWindow(ledger: ledger, hidden: $hidden, mask: $amountsHidden)
                .environment(timeDisplay)
                .modifier(MacWidgetPublication(ledger: ledger, locked: hidden, masked: amountsHidden, bookWindow: true))
                .environment(\.amountsHidden, amountsHidden)
                .modifier(MacDisplayStyle(display: ledger.display))
                .frame(minWidth: 720, minHeight: 510)
                .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
                    Task { await ledger.refreshRates() }
                }
        }
        .defaultSize(width: 1180, height: 760)
        .commands { MacBookCommands(hidden: $hidden, amountsHidden: $amountsHidden) }
        MenuBarExtra("Veyrandi", systemImage: "chart.bar", isInserted: $menuSummary) {
            MacMenuSummary(ledger: ledger, locked: hidden)
                .modifier(MacWidgetPublication(ledger: ledger, locked: hidden, masked: amountsHidden))
                .environment(\.amountsHidden, amountsHidden)
                .modifier(MacDisplayStyle(display: ledger.display))
        }.menuBarExtraStyle(.window)
        Settings {
            MacSettings(ledger: ledger, hidden: $hidden, mask: $amountsHidden)
                .environment(timeDisplay)
                .modifier(MacWidgetPublication(ledger: ledger, locked: hidden, masked: amountsHidden))
                .environment(\.amountsHidden, amountsHidden)
                .modifier(MacDisplayStyle(display: ledger.display))
        }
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
    @FocusedValue(\.macCatalog) private var catalog
    @FocusedValue(\.macCapture) private var capture
    @FocusedValue(\.macBankImport) private var bankImport
    @FocusedValue(\.macPDF) private var pdf
    @FocusedValue(\.macExport) private var exportAction
    @FocusedValue(\.macPlanningTool) private var planning
    @FocusedValue(\.macTrips) private var trips
    @FocusedValue(\.macConverter) private var converter
    @FocusedValue(\.macSearch) private var search

    var body: some Commands {
        CommandGroup(replacing: .newItem) {
            Button(entry?.wrappedValue == true ? LocalizedStringKey("Resume record") : "Add") {
                entry?.wrappedValue = true
            }
            .keyboardShortcut("n").disabled(entry == nil)
            Button("Templates and categories…") { catalog?.wrappedValue = true }.disabled(catalog == nil)
            Button("New Veyrandi Window") { openWindow(id: "book") }
                .keyboardShortcut("n", modifiers: [.option, .command])
        }
        CommandGroup(after: .importExport) {
            Button("Add from receipt, document or text…") { capture?.wrappedValue = MacCaptureStart(file: nil) }
                .disabled(capture == nil)
            Button("Import a bank file…") { bankImport?.wrappedValue = true }
                .keyboardShortcut("i", modifiers: [.command, .shift]).disabled(bankImport == nil)
            Button("Save PDF…") { pdf?.wrappedValue = true }.disabled(pdf == nil)
            Button("Export records…") { exportAction?.wrappedValue = true }
                .keyboardShortcut("e", modifiers: [.command, .shift]).disabled(exportAction == nil)
        }
        CommandGroup(after: .pasteboard) {
            Button("Edit record") { edit?.wrappedValue = true }.keyboardShortcut("e").disabled(edit == nil)
            Button("Change records…") { selection?.wrappedValue = .change }.disabled(selection == nil)
            Button("Move to Trash") { selection?.wrappedValue = .trash }
                .keyboardShortcut(.delete).disabled(selection == nil)
            Button("Search") { search?.wrappedValue = true }.keyboardShortcut("f").disabled(search == nil)
        }
        CommandMenu("Tools") {
            Button("Currency converter") { converter?.wrappedValue = true }.disabled(converter == nil)
            Button("Trips") { trips?.wrappedValue = true }.disabled(trips == nil)
            Divider()
            Group {
                Button("Spending plans") { planning?.wrappedValue = .spending }
                Button("Purchase decisions") { planning?.wrappedValue = .purchases }
                Button("Life tools") { planning?.wrappedValue = .life }
            }.disabled(planning == nil)
        }
        CommandMenu("Go to") {
            Group {
                Button("Overview") { page?.wrappedValue = .overview }.keyboardShortcut("1")
                Button("Transactions") { page?.wrappedValue = .transactions }.keyboardShortcut("2")
                Button("Planning") { page?.wrappedValue = .planning }.keyboardShortcut("3")
                Button("Capital") { page?.wrappedValue = .capital }.keyboardShortcut("4")
                Button("Analytics") { page?.wrappedValue = .analytics }.keyboardShortcut("5")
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
    @Entry var macPlanningTool: Binding<MacPlanningTool?>?
    @Entry var macTrips: Binding<Bool>?
    @Entry var macConverter: Binding<Bool>?
    @Entry var macCatalog: Binding<Bool>?
    @Entry var macCapture: Binding<MacCaptureStart?>?
    @Entry var macBankImport: Binding<Bool>?
    @Entry var macPDF: Binding<Bool>?
    @Entry var macExport: Binding<Bool>?
    @Entry var macSelection: Binding<MacSelectionCommand?>?
    @Entry var macExpenseEntry: Binding<Bool>?
    @Entry var macNavigation: Binding<MacPage>?
    @Entry var macInspector: Binding<Bool>?
    @Entry var macEdit: Binding<Bool>?
    @Entry var macSearch: Binding<Bool>?
}
