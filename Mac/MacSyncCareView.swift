import SwiftUI
import VeyrandiApplication
import VeyrandiCore

struct MacSyncCareView: View {
    let care: NativeSyncCare
    let status: NativeSyncStatus
    let message: (NativeSyncError) -> LocalizedStringKey
    @State private var entry = ""
    @State private var answering = false
    @State private var deletingEarlier = false
    @State private var startingAgain = false

    var body: some View {
        Group {
            if care.working { ProgressView().controlSize(.small) }
            if let failure = care.failure { Text(message(failure)) }
            if let question = care.question { questionContent(question) }
            if care.removal == nil, let pending = care.pending {
                Text("A device removal is not complete.")
                Button("Continue the removal") { owned { await care.continueRemoval() } }
                if !pending.stepSixStarted {
                    Button("Cancel the removal", role: .destructive) { Task { await care.cancelRemoval() } }
                }
            }
            ForEach(care.otherCopies, id: \.salt) { otherCopy($0) }
            if !care.joining.isEmpty {
                Text(MacSyncCareText.joining)
                Button("Remove device") { owned { await care.startRemoval() } }
                    .disabled(care.pending != nil)
                    .accessibilityIdentifier("mac.sync.joining.remove")
            }
            notices
            if !status.devices.isEmpty {
                LabeledContent("Devices") {
                    VStack(alignment: .trailing) { ForEach(status.devices) { MacSyncDeviceLabel(device: $0) } }
                }
            }
            if !care.unconfirmed.isEmpty {
                LabeledContent("Devices that did not confirm") {
                    VStack(alignment: .trailing) { ForEach(care.unconfirmed) { MacSyncDeviceLabel(device: $0) } }
                }
                .accessibilityIdentifier("mac.sync.unconfirmed")
                Text("Enter the kit code in the sync settings of each of these devices.")
            }
            if status.enabled { actions } else { startAgain }
        }
        .disabled(care.working)
        .task(id: status) { await care.load(status) }
        .sheet(isPresented: removalShown) { MacSyncRemovalSheet(care: care, message: message) }
    }

    @ViewBuilder private func questionContent(_ question: NativeSyncQuestion) -> some View {
        if question.laterGrant {
            Text("A device was probably removed on another device. Enter the kit code that it shows.")
        }
        Text(MacSyncCareText.reason(question.reason))
        if let entered = question.entered {
            Text(
                """
                After \(entered, format: .dateTime.day().month().year()), did you remove a device or replace the \
                iCloud copy on another device?
                """
            )
        } else {
            Text("Did you remove a device or replace the iCloud copy on another device?")
        }
        LabeledContent("Stops of this device", value: question.stops.formatted())
        HStack {
            Button("Yes") { answering = true }.accessibilityLabel(Text("Yes, I removed a device or replaced the copy"))
                .accessibilityIdentifier("mac.sync.question.yes")
            Button("No") { Task { await care.answerNo() } }.accessibilityLabel(Text("No, I did not remove a device"))
        }
        Text(
            """
            If you answer No, another device changed the records. Remove that device, and stop it in your Apple \
            Account.
            """
        )
        .foregroundStyle(.secondary)
        if answering { entryField }
    }

    @ViewBuilder private var entryField: some View {
        SecureField("Kit or kit code", text: $entry).accessibilityIdentifier("mac.sync.entryText")
        Button("Enter") {
            let text = entry
            entry = ""
            Task { if await care.enter(text) { answering = false } }
        }
        .disabled(entry.isEmpty)
        .accessibilityIdentifier("mac.sync.entryConfirm")
    }

    @ViewBuilder private func otherCopy(_ copy: NativeSyncOtherCopy) -> some View {
        Text(MacSyncCareText.otherCopy)
        LabeledContent("Copy check") { Text(verbatim: copy.copyCheck.text).font(.body.monospaced()) }
            .accessibilityIdentifier("mac.sync.otherCopy")
        if care.joining.contains(copy) {
            Text("Selected for the removal")
        } else {
            HStack {
                Button("Yes") { care.join(copy) }.accessibilityLabel(Text("Yes, a device shows this copy check"))
                    .accessibilityIdentifier("mac.sync.otherCopy.yes")
                Button("No") { Task { await care.refuse(copy) } }.accessibilityLabel(
                    Text("No device shows this copy check")
                )
                .accessibilityIdentifier("mac.sync.otherCopy.no")
            }
        }
    }

    @ViewBuilder private var notices: some View {
        let shown = MacSyncCareText.order.filter(status.notices.contains)
        if !shown.isEmpty {
            ForEach(shown, id: \.self) { Text(MacSyncCareText.notice($0)) }
            if shown.contains(where: MacSyncCareText.writable.contains) {
                Button("Write the key records of this copy") { Task { await care.writeKeyRecords() } }
                    .accessibilityIdentifier("mac.sync.writeKeyRecords")
            }
            Text(MacSyncCareText.appleAccount).foregroundStyle(.secondary).accessibilityIdentifier("mac.sync.notice")
        }
    }

    @ViewBuilder private var actions: some View {
        Button("Remove device") { owned { await care.startRemoval() } }
            .disabled(care.pending != nil || !care.joining.isEmpty)
            .accessibilityIdentifier("mac.sync.remove")
        if !answering {
            Button("Enter a new kit or kit code") {
                care.clearFailure()
                answering = true
            }
            .accessibilityIdentifier("mac.sync.enter")
        } else if care.question == nil {
            entryField
        }
        if care.earlierCopies > 0 {
            LabeledContent("Earlier copies in iCloud", value: care.earlierCopies.formatted())
            Button("Delete the earlier copies", role: .destructive) { deletingEarlier = true }
                .accessibilityIdentifier("mac.sync.deleteEarlier")
                .confirmationDialog(deleteTitle, isPresented: $deletingEarlier) {
                    Button("Delete", role: .destructive) { Task { await care.deleteEarlierCopies() } }
                        .accessibilityIdentifier("mac.sync.deleteEarlier.confirm")
                } message: {
                    Text("A device that is still in such a copy stops, and then needs the kit code or the kit.")
                }
        }
    }

    private var startAgain: some View {
        Button("Start again on this Mac", role: .destructive) { startingAgain = true }
            .accessibilityIdentifier("mac.sync.startAgain")
            .confirmationDialog("Start again on this Mac", isPresented: $startingAgain) {
                Button("Start again", role: .destructive) { Task { await care.startAgain() } }
                    .accessibilityIdentifier("mac.sync.startAgain.confirm")
            } message: {
                Text(MacSyncCareText.startAgain)
            }
    }

    private func owned(_ work: @escaping @MainActor () async -> Void) {
        Task {
            guard await MacOwnerCheck.passes(String(localized: "remove a device")) else { return }
            await work()
        }
    }

    private var deleteTitle: Text { Text("Delete \(care.earlierCopies) earlier copies in iCloud?") }

    private var removalShown: Binding<Bool> {
        Binding(get: { care.removal != nil }, set: { _ in })
    }
}

struct MacSyncDeviceLabel: View {
    let device: NativeSyncDevice

    var body: some View {
        VStack(alignment: .trailing, spacing: 4) {
            Text(verbatim: device.name)
            Text(verbatim: device.syncID.text).font(.footnote.monospaced()).foregroundStyle(.secondary)
        }
    }
}

struct MacSyncRemovalSheet: View {
    @Bindable var care: NativeSyncCare
    let message: (NativeSyncError) -> LocalizedStringKey
    @State private var check = ""

    var body: some View {
        Form {
            Section {
                switch care.removal {
                case .list(let list): listContent(list)
                case .kit(let made): kitContent(made)
                case .done(let result): doneContent(result)
                case nil: EmptyView()
                }
                if let failure = care.failure { Text(message(failure)) }
            } header: {
                Text("Remove device")
            }
            buttons
        }
        .formStyle(.grouped)
        .frame(minWidth: 480, minHeight: 420)
        .disabled(care.working)
    }

    @ViewBuilder private var buttons: some View {
        HStack {
            if care.working { ProgressView().controlSize(.small) }
            if case .done = care.removal {
                Spacer()
                Button("Done") { care.closeRemoval() }.keyboardShortcut(.defaultAction)
                    .accessibilityIdentifier("mac.sync.removal.done")
            } else if care.pending?.confirmed == true {
                Button("Close") { care.closeRemoval() }.keyboardShortcut(.cancelAction)
            } else {
                Button("Cancel") { Task { await care.cancelRemoval() } }.keyboardShortcut(.cancelAction)
                Spacer()
                switch care.removal {
                case .list:
                    Button("Next") { Task { await care.makeRemoval() } }
                        .disabled(care.selected.isEmpty && (care.pending?.joined.isEmpty ?? true))
                        .keyboardShortcut(.defaultAction)
                        .accessibilityIdentifier("mac.sync.removal.next")
                case .kit(let made):
                    Button("Remove") { Task { await care.completeRemoval() } }
                        .disabled(check.trimmingCharacters(in: .whitespaces) != String(made.kit.text.suffix(6)))
                        .keyboardShortcut(.defaultAction)
                        .accessibilityIdentifier("mac.sync.removal.confirm")
                default: EmptyView()
                }
            }
        }
    }

    @ViewBuilder private func listContent(_ list: NativeSyncRemovalList) -> some View {
        if list.fromStop { Text("Sync is stopped. The removal starts from the records on this device.") }
        if list.unopened > 0 {
            LabeledContent("Records that the new copy will not hold", value: list.unopened.formatted())
        }
        Text(MacSyncCareText.selection).foregroundStyle(.secondary)
        ForEach(list.devices) { device in
            Toggle(isOn: selection(device.id)) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(verbatim: device.name)
                    Text(verbatim: device.syncID.text).font(.footnote.monospaced())
                    Group {
                        Text("Last sync \(device.lastSync, format: .dateTime.day().month().year())")
                        Text("First seen \(device.firstRead, format: .dateTime.day().month().year())")
                        if list.devices.count(where: { $0.name == device.name }) > 1 {
                            Text("Same name as another device")
                        }
                        if device.recordDeleted { Text("Record deleted") }
                        if list.notInOther.contains(device.id) { Text("Not in the other copy") }
                        if list.newHere.contains(device.id) { Text("New in this copy") }
                    }
                    .font(.footnote).foregroundStyle(.secondary)
                }
            }
            .accessibilityIdentifier("mac.sync.removal.device")
        }
        Toggle("Each other device needs the recovery kit", isOn: $care.withoutGrants)
        Text(MacSyncCareText.limits).accessibilityIdentifier("mac.sync.removal.limits")
    }

    @ViewBuilder private func kitContent(_ made: NativeSyncRemovalKit) -> some View {
        Text("New recovery kit. Valid when the removal is complete. Keep it in a safe place.")
        Text(verbatim: made.kit.text).font(.body.monospaced()).textSelection(.enabled)
            .accessibilityIdentifier("mac.sync.removal.kit")
        LabeledContent("Kit code") { Text(verbatim: made.kitCode.text).font(.body.monospaced()) }
            .accessibilityIdentifier("mac.sync.removal.kitCode")
        SecureField("Last 6 characters", text: $check).accessibilityIdentifier("mac.sync.removal.check")
    }

    @ViewBuilder private func doneContent(_ result: NativeSyncRemovalResult) -> some View {
        LabeledContent("Kit code") { Text(verbatim: result.kitCode.text).font(.body.monospaced()) }
            .accessibilityIdentifier("mac.sync.removal.doneCode")
        Text("Enter this kit code in the sync settings of each other device.")
        if !result.signalWritten {
            Text(MacSyncCareText.noSignal)
            Text(MacSyncCareText.appleAccount)
        }
        if !result.unconfirmed.isEmpty {
            LabeledContent("Devices that did not confirm") {
                VStack(alignment: .trailing) { ForEach(result.unconfirmed) { MacSyncDeviceLabel(device: $0) } }
            }
        }
    }

    private func selection(_ id: UUID) -> Binding<Bool> {
        Binding(
            get: { care.selected.contains(id) },
            set: { if $0 { care.selected.insert(id) } else { care.selected.remove(id) } })
    }
}

enum MacSyncCareText {
    static let order: [NativeSyncNotice] = [
        .leftKeyRecord, .refusedKeyRecord, .zoneKeyRecordMissing, .otherZoneKeyRecord, .keyRecordNotWritten,
        .manyCopies, .listFull, .manyDevices,
    ]
    static let writable: Set<NativeSyncNotice> = [
        .leftKeyRecord, .refusedKeyRecord, .zoneKeyRecordMissing, .otherZoneKeyRecord, .keyRecordNotWritten,
    ]
    static var appleAccount: LocalizedStringKey {
        """
        Only your Apple Account stops a removed device: sign out of iCloud on it, or change the password and \
        remove it from the device list.
        """
    }
    static var otherCopy: LocalizedStringKey {
        """
        iCloud holds another copy of this book that does not continue the copy of this device. A device that you \
        removed can be in it. This device does not move to it. Does one of your devices show this copy check in \
        Show recovery kit?
        """
    }
    static var joining: LocalizedStringKey {
        """
        Do this on one device only. Select each device that you removed on any device, also long ago. Then enter \
        the new kit code on each other device, and destroy the kit of the other copy.
        """
    }
    static var startAgain: LocalizedStringKey {
        """
        This device forgets each recovery kit of this book that it held. After that it accepts each kit, also an \
        old kit that a removed device holds. Use it only when this device cannot join the current copy, and then \
        join with the newest kit.
        """
    }
    static var limits: LocalizedStringKey {
        """
        The removed device keeps the records that it already has. Each other device needs the kit code of the \
        new kit. Only your Apple Account stops the writes of a removed device: sign out of iCloud on it, or \
        change the password and remove it from the device list. Do this first when a removal does not complete. \
        In a shared book, sharing stops, and you invite the members again.
        """
    }
    static var noSignal: LocalizedStringKey {
        """
        The other devices got no signal. A device stops when it finds its new kit or finds its copy gone. Until \
        you enter the kit code on it, it can use the old copy, which the removed device reads.
        """
    }
    static var selection: LocalizedStringKey {
        """
        Select each device that you do not recognize. Compare the 16 characters of each device that stays with \
        the sync settings on that device.
        """
    }

    static func notice(_ notice: NativeSyncNotice) -> LocalizedStringKey {
        switch notice {
        case .leftKeyRecord:
            """
            The iCloud key record is that of an earlier copy. Another device changed it. A device without the \
            kit code can still use the earlier copy.
            """
        case .refusedKeyRecord:
            """
            The iCloud key record is one that you refused. Another device changed it. A device without the kit \
            code can still use an earlier copy.
            """
        case .zoneKeyRecordMissing: "The key record of this copy is missing in iCloud. Another device deleted it."
        case .otherZoneKeyRecord: "The key record of this copy in iCloud is different. Another device changed it."
        case .keyRecordNotWritten: "This device could not write its key record. Another device changes it."
        case .manyCopies: "iCloud holds many copies of this book. This device reads them over several syncs."
        case .listFull: "This device keeps the largest number of earlier kits and copies. It adds no more of them."
        case .manyDevices: "This copy holds too many device records. This device adds no more of them."
        case .otherCopy: "iCloud holds another copy of this book."
        }
    }

    static func reason(_ reason: NativeSyncStop.Reason) -> LocalizedStringKey {
        switch reason {
        case .otherKeyRecord: "iCloud holds the key record of another copy of this book."
        case .preparing: "iCloud holds the key record of a copy that is not complete."
        case .retired: "iCloud holds the key record of a deleted copy."
        case .undecodable: "iCloud holds a key record that this device cannot read."
        case .noKeyRecord: "iCloud holds no key record of this book."
        case .zoneMissing: "The iCloud copy of this device is missing."
        case .laterGrant: "Another copy in iCloud holds a new kit for this device."
        }
    }
}
