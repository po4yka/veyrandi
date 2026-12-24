#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeSyncRemovalSheet: View {
        @Bindable var care: NativeSyncCare
        @State private var check = ""
        @State private var slow = false

        var body: some View {
            NavigationStack {
                LumenForm {
                    switch care.removal {
                    case .list(let list): listContent(list)
                    case .kit(let made): kitContent(made)
                    case .done(let result): doneContent(result)
                    case nil: EmptyView()
                    }
                    if let failure = care.failure { Text.shell(NativeSyncSettings.message(failure)) }
                }
                .navigationTitle(Text.shell("sync.removal.title"))
                .toolbarTitleDisplayMode(.inline)
                .toolbar { toolbar }
                .interactiveDismissDisabled(care.working || care.pending?.made != nil && !isDone)
                .disabled(care.working)
                .lumenSlow(care.working, $slow)
                .accessibilityIdentifier("native.sync.removal")
            }
        }

        @ToolbarContentBuilder private var toolbar: some ToolbarContent {
            if case .done = care.removal {
                ToolbarItem(placement: .confirmationAction) {
                    Button {
                        care.closeRemoval()
                    } label: {
                        Text.shell("Done")
                    }
                    .accessibilityIdentifier("native.sync.removal.done")
                }
            } else if care.pending?.stepSixStarted == true {
                ToolbarItem(placement: .cancellationAction) {
                    Button {
                        care.closeRemoval()
                    } label: {
                        Text.shell("Close")
                    }
                    .accessibilityIdentifier("native.sync.removal.close")
                }
            } else {
                ToolbarItem(placement: .cancellationAction) {
                    Button {
                        Task { await care.cancelRemoval() }
                    } label: {
                        Text.shell("Cancel")
                    }
                    .accessibilityIdentifier("native.sync.removal.cancel")
                }
                ToolbarItem(placement: .confirmationAction) { next }
            }
        }

        private var isDone: Bool {
            if case .done = care.removal { true } else { false }
        }

        @ViewBuilder private var next: some View {
            if care.working, slow {
                LumenSpinner()
            } else {
                step.disabled(care.working)
            }
        }

        @ViewBuilder private var step: some View {
            switch care.removal {
            case .list:
                Button {
                    Task { await care.makeRemoval() }
                } label: {
                    Text.shell("Next")
                }
                .disabled(care.selected.isEmpty && (care.pending?.joined.isEmpty ?? true))
                .accessibilityIdentifier("native.sync.removal.next")
            case .kit(let made):
                Button {
                    Task { await care.completeRemoval() }
                } label: {
                    Text.shell("sync.removal.confirm")
                }
                .disabled(
                    care.pending?.confirmed != true
                        && check.trimmingCharacters(in: .whitespaces) != String(made.kit.text.suffix(6))
                )
                .accessibilityIdentifier("native.sync.removal.confirm")
            default: EmptyView()
            }
        }

        @ViewBuilder private func listContent(_ list: NativeSyncRemovalList) -> some View {
            if list.fromStop || list.unopened > 0 {
                Section {
                    if list.fromStop {
                        Text.shell("Sync is stopped. The removal starts from the records on this device.")
                    }
                    if list.unopened > 0 {
                        LabeledContent {
                            Text(list.unopened, format: .number)
                        } label: {
                            Text.shell("Records that the new copy will not hold")
                        }
                    }
                }
            }
            Section {
                ForEach(list.devices) { device in
                    Toggle(isOn: selection(device.id)) {
                        NativeSyncRemovalRow(
                            device: device, list: list,
                            sameName: list.devices.count { $0.name == device.name } > 1)
                    }
                    .accessibilityIdentifier("native.sync.removal.device")
                }
            } header: {
                Text.shell("Devices to remove")
            } footer: {
                Text.shell(NativeSyncCareText.selection)
            }
            Section {
                Toggle(isOn: $care.withoutGrants) {
                    Text.shell("Each other device needs the recovery kit")
                }
                .accessibilityIdentifier("native.sync.removal.withoutGrants")
            } footer: {
                Text.shell(NativeSyncCareText.limits)
            }
            .accessibilityIdentifier("native.sync.removal.limits")
        }

        private func kitContent(_ made: NativeSyncRemovalKit) -> some View {
            Group {
                Section {
                    Text(verbatim: made.kit.text).font(Font.allo(.body).monospacedDigit()).textSelection(.enabled)
                        .accessibilityIdentifier("native.sync.removal.kit")
                    LabeledContent {
                        Text(verbatim: made.kitCode.text).font(Font.allo(.body).monospacedDigit())
                    } label: {
                        Text.shell("Kit code")
                    }
                    .accessibilityIdentifier("native.sync.removal.kitCode")
                } header: {
                    Text.shell("New recovery kit")
                } footer: {
                    Text.shell("Valid when the removal is complete. Keep it in a safe place.")
                }
                Section {
                    TextField(text: $check) { Text.shell("Last 6 characters").foregroundStyle(Lumen.secondaryInk) }
                        .textInputAutocapitalization(.never).autocorrectionDisabled()
                        .accessibilityIdentifier("native.sync.removal.check")
                } header: {
                    Text.shell("Confirm that you saved it")
                }
            }
        }

        private func doneContent(_ result: NativeSyncRemovalResult) -> some View {
            Group {
                Section {
                    LabeledContent {
                        Text(verbatim: result.kitCode.text).font(Font.allo(.body).monospacedDigit())
                    } label: {
                        Text.shell("Kit code")
                    }
                    .accessibilityIdentifier("native.sync.removal.doneCode")
                } footer: {
                    Text.shell("Enter this kit code in the sync settings of each other device.")
                }
                if !result.signalWritten {
                    Section {
                        Text.shell(NativeSyncCareText.noSignal)
                    } footer: {
                        Text.shell(NativeSyncCareText.appleAccount)
                    }
                }
                if !result.unconfirmed.isEmpty {
                    Section {
                        ForEach(result.unconfirmed) { NativeSyncDeviceLabel(device: $0) }
                    } header: {
                        Text.shell("Devices that did not confirm")
                    }
                }
            }
        }

        private func selection(_ id: UUID) -> Binding<Bool> {
            Binding(
                get: { care.isSelected(id) },
                set: { care.select(id, $0) })
        }
    }

    struct NativeSyncRemovalRow: View {
        let device: NativeSyncDevice
        let list: NativeSyncRemovalList
        let sameName: Bool

        var body: some View {
            VStack(alignment: .leading, spacing: 4) {
                NativeSyncDeviceLabel(device: device)
                Group {
                    Text.shell("Last sync \(device.lastSync, format: .dateTime.day().month().year())")
                    Text.shell("First seen \(device.firstRead, format: .dateTime.day().month().year())")
                    if sameName { Text.shell("Same name as another device") }
                    if device.recordDeleted { Text.shell("Record deleted") }
                    if list.notInOther.contains(device.id) { Text.shell("Not in the other copy") }
                    if list.newHere.contains(device.id) { Text.shell("New in this copy") }
                }
                .font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
            }
        }
    }
#endif
