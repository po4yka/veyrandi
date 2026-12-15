import AppKit
import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

@MainActor @Observable
private final class MacTransferAccess {
    var visible = false
    var allowed: Bool { visible && NSApp.isActive }
}

struct MacTransferPanel: View {
    let ledger: MacLedger
    @Environment(\.dismiss) private var dismiss
    @Environment(\.amountsHidden) private var masked
    @Environment(\.scenePhase) private var phase
    @AppStorage(VeyrandiMacApp.setting("macBookHidden")) private var locked = false
    @State private var access = MacTransferAccess()
    @State private var export: NativeDataExportSession?
    @State private var restore: NativeDataRestoreSession?
    @State private var failed = false
    @State private var loadFailed = false
    @State private var restoring = false
    @State private var opening = false
    @State private var saving = false
    private var visible: Bool { !masked && !locked && phase == .active && !ledger.bookReadFailed }
    private var busy: Bool { export?.isBusy == true || restore?.isBusy == true || opening || saving }

    var body: some View {
        VStack {
            HStack {
                Picker("Backup and export", selection: $restoring) {
                    Text("Backup and export").tag(false)
                    Text("Restore").tag(true)
                }.labelsHidden().pickerStyle(.segmented).fixedSize().disabled(busy)
                Spacer()
                Button("Done") { dismiss() }.keyboardShortcut(.cancelAction).disabled(busy)
            }.padding([.horizontal, .top])
            Form {
                if loadFailed {
                    Text("The book could not be opened. Check the list of spaces.")
                }
                if restoring, let restore {
                    MacRestorePanel(ledger: ledger, session: restore, busy: $opening)
                } else if let export {
                    MacExportPanel(session: export, saving: $saving)
                } else if failed {
                    Button("Retry") { Task { await load() } }
                } else {
                    ProgressView()
                }
            }.formStyle(.grouped)
        }
        .frame(minWidth: 540, idealWidth: 610, minHeight: 450, idealHeight: 560)
        .interactiveDismissDisabled(busy)
        .onChange(of: visible, initial: true) { access.visible = visible }
        .onDisappear {
            access.visible = false; export?.cancelPreparation()
        }
        .task {
            access.visible = visible; await load()
        }
    }

    private func load() async {
        guard let store = ledger.store else { failed = true; return }
        failed = false
        let authorize = { @MainActor [weak access, weak ledger] in
            access?.allowed == true && ledger?.bookReadFailed == false
        }
        let inbound = store.dataRestore(mayDisclose: authorize) { current in
            do {
                try await ledger.load(current, from: store)
                dismiss()
            } catch { loadFailed = true }
        }
        restore = inbound
        await inbound.load()
        do {
            let outbound = try await store.dataExport(mayDisclose: authorize)
            await outbound.load()
            export = outbound
        } catch { failed = true }
    }
}

struct MacArchiveFacts: View {
    let snapshot: NativeDataBookSnapshot
    var includesAttachments = true

    var body: some View {
        let book = snapshot.source.ledger
        LabeledContent("Accounts") { Text(book.accounts.count, format: .number) }
        LabeledContent("Accepted records") { Text(book.events.count, format: .number) }
        LabeledContent("Current records") {
            Text(book.events.filter { $0.metadata.state.hasFinancialEffect }.count, format: .number)
        }
        LabeledContent("Trash groups") { Text(book.trash.count, format: .number) }
        LabeledContent("Retained drafts") {
            Text(snapshot.inputs.drafts.count + snapshot.inputs.planningDrafts.count, format: .number)
        }
        LabeledContent("Pending command reviews") { Text(snapshot.inputs.commandReviews.count, format: .number) }
        LabeledContent("Retained analysis") { Text(snapshot.inputs.analysis.count, format: .number) }
        if includesAttachments {
            LabeledContent("Attachments") { Text(snapshot.attachments.count, format: .number) }
        }
        LabeledContent("Imported files") { Text(snapshot.importedSources.count, format: .number) }
        ForEach(book.openings, id: \.id) { opening in
            if let unit = book.units.first(where: { $0.id == opening.accountUnit.id }),
                let account = book.accounts.first(where: { $0.id == unit.account.id })
            {
                LabeledContent(account.name) {
                    LumenMoneyText(money: opening.amount, size: .row)
                }
            }
        }
    }
}
