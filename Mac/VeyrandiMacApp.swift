import SwiftUI
import VeyrandiApplication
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
    private static let bookGuard = MacBookGuard.hidingBook(key: setting("macBookHidden"))

    init() {
        _ = Self.bookGuard
        MacQuickEntry.shared.start()
    }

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

    static var testWindowSize: CGSize? {
        #if DEBUG
            let parts = ProcessInfo.processInfo.environment["VEYRANDI_MAC_TEST_WINDOW_SIZE"]?
                .split(separator: "x").compactMap { Double($0) }
            if let parts, parts.count == 2 { return CGSize(width: parts[0], height: parts[1]) }
            if ProcessInfo.processInfo.environment["VEYRANDI_MAC_TEST_BOOK"] != nil {
                return CGSize(width: 1180, height: 760)
            }
        #endif
        return nil
    }

    var body: some Scene {
        WindowGroup("Veyrandi", id: "book") {
            MacLedgerWindow(ledger: ledger, hidden: $hidden, mask: $amountsHidden)
                .environment(timeDisplay)
                .modifier(MacWidgetPublication(ledger: ledger, locked: hidden, masked: amountsHidden, bookWindow: true))
                .environment(\.amountsHidden, amountsHidden)
                .modifier(MacDisplayStyle(display: ledger.display))
                .font(Font.allo(.body))
                .frame(minWidth: 720, minHeight: 510)
                .onAppear {
                    guard let size = Self.testWindowSize else { return }
                    for window in NSApp.windows where window.isVisible && window.canBecomeMain {
                        window.setContentSize(size)
                    }
                }
                .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
                    Task { await ledger.refreshRates() }
                }
        }
        .defaultSize(width: 1180, height: 760)
        .commands {
            MacBookCommands(
                locale: ledger.display.interface?.value?.displayLocale(overriding: .autoupdatingCurrent)
                    ?? .autoupdatingCurrent, hidden: $hidden, amountsHidden: $amountsHidden)
        }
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
    let locale: Locale

    private func title(_ key: LocalizedStringResource) -> String {
        var resource = key
        resource.locale = locale
        return String(localized: resource)
    }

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
    @FocusedValue(\.macPlanSection) private var planning
    @FocusedValue(\.macConverter) private var converter
    @FocusedValue(\.macSearch) private var search

    var body: some Commands {
        CommandGroup(replacing: .newItem) {
            Button(entry?.wrappedValue == true ? title("Resume record") : title("Add")) {
                entry?.wrappedValue = true
            }
            .keyboardShortcut("n").disabled(entry == nil)
            Button(title("Templates and categories…")) { catalog?.wrappedValue = true }.disabled(catalog == nil)
            Button(title("New Veyrandi Window")) { openWindow(id: "book") }
                .keyboardShortcut("n", modifiers: [.option, .command])
        }
        CommandGroup(after: .importExport) {
            Button(title("Add from receipt, document or text…")) { capture?.wrappedValue = MacCaptureStart(file: nil) }
                .disabled(capture == nil)
            Button(title("Import a bank file…")) { bankImport?.wrappedValue = true }
                .keyboardShortcut("i", modifiers: [.command, .shift]).disabled(bankImport == nil)
            Button(title("Save PDF…")) { pdf?.wrappedValue = true }.disabled(pdf == nil)
            Button(title("Export records…")) { exportAction?.wrappedValue = true }
                .keyboardShortcut("e", modifiers: [.command, .shift]).disabled(exportAction == nil)
        }
        CommandGroup(after: .pasteboard) {
            Button(title("Edit record")) { edit?.wrappedValue = true }.keyboardShortcut("e").disabled(edit == nil)
            Button(title("Change records…")) { selection?.wrappedValue = .change }.disabled(selection == nil)
            Button(title("Move to Trash")) { selection?.wrappedValue = .trash }
                .keyboardShortcut(.delete).disabled(selection == nil)
            Button(title("Search")) { search?.wrappedValue = true }.keyboardShortcut("f").disabled(search == nil)
        }
        CommandMenu(title("Tools")) {
            Button(title("Currency converter")) { converter?.wrappedValue = true }.disabled(converter == nil)
            Divider()
            Group {
                Button(title("Trips and events")) { planning?.wrappedValue = .trip }
                Button(title("Spending plans")) { planning?.wrappedValue = .spending }
                Button(title("Purchase decisions")) { planning?.wrappedValue = .purchases }
                Button(title("Life tools")) { planning?.wrappedValue = .life }
            }.disabled(planning == nil)
        }
        CommandMenu(title("Go to")) {
            Group {
                Button(title("Overview")) { page?.wrappedValue = .overview }.keyboardShortcut("1")
                Button(title("Transactions")) { page?.wrappedValue = .transactions }.keyboardShortcut("2")
                Button(title("Planning")) { page?.wrappedValue = .planning }.keyboardShortcut("3")
                Button(title("Capital")) { page?.wrappedValue = .capital }.keyboardShortcut("4")
                Button(title("Analytics")) { page?.wrappedValue = .analytics }.keyboardShortcut("5")
                Button(title("Review")) { page?.wrappedValue = .review }.keyboardShortcut("6")
            }.disabled(page == nil)
        }
        CommandGroup(after: .sidebar) {
            Button(title("Inspector")) { inspector?.wrappedValue.toggle() }
                .keyboardShortcut("i", modifiers: [.command, .option]).disabled(inspector == nil)
            Button(amountsHidden ? title("Show amounts") : title("Hide amounts")) { amountsHidden.toggle() }
                .keyboardShortcut("a", modifiers: [.command, .shift]).disabled(hidden)
            Button(title("Hide book")) { hidden = true }
                .keyboardShortcut("l", modifiers: [.command, .shift]).disabled(hidden)
        }
        CommandGroup(replacing: .help) {}
    }
}

extension FocusedValues {
    @Entry var macPlanSection: Binding<MacPlanKind>?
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
