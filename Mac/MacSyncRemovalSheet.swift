import SwiftUI
import VeyrandiApplication
import VeyrandiPresentation

struct MacSyncRemovalSheet: View {
    @Environment(\.locale) private var locale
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
            } else if care.pending?.stepSixStarted == true {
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
                        .disabled(
                            care.pending?.confirmed != true
                                && check.trimmingCharacters(in: .whitespaces) != String(made.kit.text.suffix(6))
                        )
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
            LabeledContent(
                "Records that the new copy will not hold", value: list.unopened.formatted(.number.locale(locale))
            )
        }
        Text(MacSyncCareText.selection).foregroundStyle(.secondary)
        ForEach(list.devices) { device in
            Toggle(isOn: selection(device.id)) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(verbatim: device.name)
                    Text(verbatim: device.syncID.text).font(Font.allo(.footnote).monospacedDigit())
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
                    .font(Font.allo(.footnote)).foregroundStyle(.secondary)
                }
            }
            .accessibilityIdentifier("mac.sync.removal.device")
        }
        Toggle("Each other device needs the recovery kit", isOn: $care.withoutGrants)
        Text(MacSyncCareText.limits).accessibilityIdentifier("mac.sync.removal.limits")
    }

    @ViewBuilder private func kitContent(_ made: NativeSyncRemovalKit) -> some View {
        Text("New recovery kit. Valid when the removal is complete. Keep it in a safe place.")
        Text(verbatim: made.kit.text).font(Font.allo(.body).monospacedDigit()).textSelection(.enabled)
            .accessibilityIdentifier("mac.sync.removal.kit")
        LabeledContent("Kit code") { Text(verbatim: made.kitCode.text).font(Font.allo(.body).monospacedDigit()) }
            .accessibilityIdentifier("mac.sync.removal.kitCode")
        SecureField("Last 6 characters", text: $check).accessibilityIdentifier("mac.sync.removal.check")
    }

    @ViewBuilder private func doneContent(_ result: NativeSyncRemovalResult) -> some View {
        LabeledContent("Kit code") { Text(verbatim: result.kitCode.text).font(Font.allo(.body).monospacedDigit()) }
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
