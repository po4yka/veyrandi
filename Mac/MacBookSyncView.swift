import AppKit
import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

struct MacBookSyncView: View {
    @Environment(\.locale) private var locale
    let ledger: MacLedger
    let covered: Bool
    let close: () -> Void
    @State private var input = ""
    @State private var revealed: NativeSyncRecoveryKit?
    @State private var code: CGImage?
    @State private var codes: NativeSyncKitCodes?
    @State private var confirmation = ""
    @State private var confirmingOff = false
    @State private var transfer = false
    @Environment(\.amountsHidden) private var masked

    var body: some View {
        Form {
            Section {
                if ledger.books.count > 1, let space = ledger.read?.ledger.spaceID {
                    let selection = Binding(get: { space }, set: { id in Task { await ledger.select(id) } })
                    Picker("Book", selection: selection) {
                        ForEach(ledger.books, id: \.spaceID) { book in
                            Text(verbatim: book.name).tag(book.spaceID)
                        }
                    }
                    .disabled(ledger.changingBook || ledger.retentionUnknown || revealed != nil)
                    .accessibilityIdentifier("bookPicker")
                }
                if let revealed {
                    recovery(revealed)
                } else if !ledger.cloudAvailable {
                    Text("This build needs an iCloud provisioning profile to sync.")
                } else if ledger.status.enabled {
                    enabled
                } else {
                    enrollment
                }
                if let failure = ledger.syncFailure { syncFailure(failure) }
                if revealed == nil, ledger.cloudAvailable, let care = ledger.care {
                    MacSyncCareView(care: care, status: ledger.status, message: message)
                }
            } header: {
                Label("iCloud sync", systemImage: "icloud").font(Font.allo(.body, weight: .medium))
            }
            .disabled(ledger.changingBook && revealed == nil)
            if ledger.changingBook { ProgressView() }
            if revealed == nil {
                Section {
                    Button("Backup, export and restore…") { transfer = true }
                        .disabled(
                            masked || covered || ledger.changingBook || ledger.bookReadFailed || ledger.store == nil
                        )
                        .accessibilityIdentifier("bookTransfer")
                }
                Button("Done", action: close).keyboardShortcut(.cancelAction)
            }
        }
        .formStyle(.grouped)
        .task(id: ledger.status) {
            guard revealed == nil, ledger.cloudAvailable, let care = ledger.care else { return }
            await care.load(ledger.status)
        }
        .sheet(isPresented: $transfer) {
            MacTransferPanel(ledger: ledger).modifier(MacSheetPrivacy())
        }
        .sheet(isPresented: removalShown) {
            if !covered, let care = ledger.care { MacSyncRemovalSheet(care: care, message: message) }
        }
        .task(id: revealed) {
            code = revealed?.qrCode
            codes = nil
            if let revealed { codes = await ledger.care?.codes(of: revealed) }
        }
        .confirmationDialog("Turn off iCloud sync on this Mac?", isPresented: $confirmingOff) {
            Button("Turn off", role: .destructive) { Task { await ledger.disable() } }
                .accessibilityIdentifier("mac.sync.disable.confirm")
        } message: {
            Text("Your book stays on this Mac and in iCloud. Keep your recovery kit to reconnect.")
        }
    }

    private var removalShown: Binding<Bool> {
        Binding(get: { !covered && ledger.care?.removal != nil }, set: { _ in })
    }

    @ViewBuilder private var enrollment: some View {
        Text("Use the same Apple Account on both devices. Veyrandi encrypts records before upload.")
        Button("Turn on iCloud sync") {
            Task {
                revealed = await ledger.enable()
                await ledger.sync()
            }
        }
        SecureField("Recovery kit from the other device", text: $input)
        Button("Join book") {
            let kit = input
            input = ""
            Task { await ledger.join(kit) }
        }
        .disabled(input.isEmpty || ledger.retentionUnknown)
    }

    @ViewBuilder private var enabled: some View {
        if let last = ledger.status.lastSync {
            LabeledContent("Last sync") { Text(last, format: .dateTime.day().month().hour().minute()) }
        }
        if ledger.status.waitingCommands > 0 {
            LabeledContent(
                "Changes waiting to sync", value: ledger.status.waitingCommands.formatted(.number.locale(locale))
            )
        }
        if ledger.status.damaged > 0 { Text("Some iCloud records cannot be read.") }
        if !ledger.status.conflicts.isEmpty { Text("Review conflicting changes on your iPhone.") }
        Button("Sync now") { Task { await ledger.sync() } }
        Button("Show recovery kit") {
            Task {
                guard await MacOwnerCheck.passes("show the recovery kit", in: locale) else { return }
                revealed = await ledger.kit()
            }
        }
        .accessibilityIdentifier("mac.sync.showKit")
        Button("Turn off on this Mac", role: .destructive) { confirmingOff = true }
            .accessibilityIdentifier("mac.sync.disable")
    }

    @ViewBuilder private func recovery(_ kit: NativeSyncRecoveryKit) -> some View {
        Text("Save this recovery kit in a safe place. You need it to open the book on another device.")
        if let code {
            Image(code, scale: 2, label: Text("QR code of the recovery kit"))
                .padding(16).background(.white).frame(maxWidth: .infinity)
        }
        Text("Scan this code in Veyrandi on your iPhone, in Join with a recovery kit.")
        Text(verbatim: kit.text).font(Font.allo(.body).monospacedDigit()).accessibilityIdentifier("mac.sync.kit")
        if let codes {
            LabeledContent("Kit code") { Text(verbatim: codes.kitCode.text).font(Font.allo(.body).monospacedDigit()) }
                .accessibilityIdentifier("mac.sync.kitCode")
            LabeledContent("Copy check") {
                Text(verbatim: codes.copyCheck.text).font(Font.allo(.body).monospacedDigit())
            }
        }
        if ledger.care?.question != nil {
            Text("This is the kit of the copy of this device. It is not the answer to the question on this device.")
        }
        Button("Copy") { Self.copy(kit.text) }
            .accessibilityLabel(Text("Copy the recovery kit"))
            .accessibilityInputLabels([Text("Copy"), Text("Copy the recovery kit")])
        SecureField("Last 6 characters", text: $confirmation).accessibilityIdentifier("mac.sync.kitCheck")
        Button("Done") {
            revealed = nil; confirmation = ""
            Self.clearCopy()
        }
        .disabled(confirmation != String(kit.text.suffix(6)))
        .accessibilityIdentifier("mac.sync.kitDone")
    }

    private static var copied: Int?
    private static var copyTimer: Task<Void, Never>?
    private static var quitting: (any NSObjectProtocol)?

    private static func copy(_ text: String) {
        let board = NSPasteboard.general
        board.prepareForNewContents(with: .currentHostOnly)
        board.setString(text, forType: .string)
        board.setString("", forType: .init("org.nspasteboard.ConcealedType"))
        copied = board.changeCount
        if quitting == nil {
            quitting = NotificationCenter.default.addObserver(
                forName: NSApplication.willTerminateNotification, object: nil, queue: .main
            ) { _ in MainActor.assumeIsolated { clearCopy() } }
        }
        copyTimer?.cancel()
        copyTimer = Task {
            do { try await Task.sleep(for: .seconds(120)) } catch { return }
            clearCopy()
        }
    }

    private static func clearCopy() {
        copyTimer?.cancel()
        copyTimer = nil
        if let copied, NSPasteboard.general.changeCount == copied { NSPasteboard.general.clearContents() }
        copied = nil
    }

}

extension MacBookSyncView {
    private func relatedTitle(_ object: NativeRelatedObject) -> LocalizedStringKey {
        switch object {
        case .life: "Life tools"
        case .overview: "Overview"
        case .purchases: "Purchases"
        case .attachments, .blob: "Attachments"
        }
    }

    @ViewBuilder
    private func syncFailure(_ failure: NativeSyncError) -> some View {
        if case .relatedConflict(let conflict) = failure {
            Text(relatedTitle(conflict.object))
            if conflict.canPublish {
                Button("Keep this device's version") {
                    Task { await ledger.sync(choice: .init(conflict: conflict, keepLocal: true)) }
                }
            }
            Button("Keep the other device's version") {
                Task { await ledger.sync(choice: .init(conflict: conflict, keepLocal: false)) }
            }
        } else {
            Text(message(failure))
        }
    }

    private func message(_ error: NativeSyncError) -> LocalizedStringKey {
        switch error {
        case .wrongRecoveryKit, .otherBook: "Check the recovery kit and try again."
        case .accountUnavailable: "Sign in to iCloud and try again."
        case .bookOnThisDevice: "Select this book on the Mac before joining."
        case .cloudRecoveryKeyUnavailable:
            "The iCloud recovery key is unavailable. Keep your recovery kit. Your changes are saved on this device."
        case .notEnabled, .cloudCopyRemoved: "The book could not be found in iCloud."
        case .missingKey, .keyReplaced, .alreadyEnabled: "Reconnect with the current recovery kit."
        case .notRebuildable: "This book cannot be rebuilt from its command history."
        case .accessEnded: "This device no longer has access."
        case .storageFull: "Free some storage and try again."
        default: removalMessage(error)
        }
    }
}

extension MacBookSyncView {
    private func removalMessage(_ error: NativeSyncError) -> LocalizedStringKey {
        switch error {
        case .stopStored: "Sync is stopped on this device. Your records stay here."
        case .removalNotDone: "The device was not removed. The recovery kit that was shown is not valid."
        case .removalNotComplete: "The removal is not complete. Connect to the internet and try again."
        case .keyRecordChanged: "Another device is changing the iCloud key of this book. Try again later."
        case .heldKit, .wrongKitCode, .wholeKitNeeded, .twoCopies, .copyNotOpen, .notContinued: kitMessage(error)
        default: "Could not sync. Check the connection and try again."
        }
    }

    private func kitMessage(_ error: NativeSyncError) -> LocalizedStringKey {
        switch error {
        case .heldKit: "This device already used this recovery kit. Join with the new recovery kit."
        case .wrongKitCode: "This kit code does not match. Check it on the device that shows it and try again."
        case .wholeKitNeeded: "Enter the whole recovery kit. A kit code is not enough here."
        case .twoCopies: "This kit opens more than one copy in iCloud. Enter the whole recovery kit."
        case .copyNotOpen:
            "A copy in iCloud is not open. A device of that copy must write its key records, then try again."
        default:
            """
            This copy does not continue the copy of this device. Use Start again on this Mac, then join with the \
            newest kit.
            """
        }
    }
}
