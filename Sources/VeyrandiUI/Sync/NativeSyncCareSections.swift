#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeSyncCareSections: View {
        let care: NativeSyncCare
        let notices: Set<NativeSyncNotice>
        @Binding var entering: Bool
        @State private var deletingEarlier = false
        @State private var deletes = false

        var body: some View {
            if let failure = care.failure {
                Section { Text.shell(NativeSyncSettings.message(failure)) }
                    .accessibilityIdentifier("native.sync.care.failure")
            }
            if let question = care.question { questionSection(question) }
            if care.removal == nil, let pending = care.pending { pendingSection(pending) }
            ForEach(care.otherCopies, id: \.salt) { otherCopySection($0) }
            if !care.joining.isEmpty { joiningSection }
            noticeSection
            if !care.unconfirmed.isEmpty {
                Section {
                    ForEach(care.unconfirmed) { NativeSyncDeviceLabel(device: $0) }
                } header: {
                    Text.shell("Devices that did not confirm")
                } footer: {
                    Text.shell("Enter the kit code in the sync settings of each of these devices.")
                }
                .accessibilityIdentifier("native.sync.unconfirmed")
            }
            if care.earlierCopies > 0 { earlierSection }
        }

        private func questionSection(_ question: NativeSyncQuestion) -> some View {
            Section {
                if question.laterGrant {
                    Text.shell("A device was probably removed on another device. Enter the kit code that it shows.")
                }
                Text.shell(NativeSyncCareText.reason(question.reason))
                    .accessibilityIdentifier("native.sync.question")
                if let entered = question.entered {
                    Text.shell(
                        """
                        After \(entered, format: .dateTime.day().month().year()), did you remove a device or \
                        replace the iCloud copy on another device?
                        """
                    )
                } else {
                    Text.shell("Did you remove a device or replace the iCloud copy on another device?")
                }
                LabeledContent {
                    Text(question.stops, format: .number)
                } label: {
                    Text.shell("Stops of this device")
                }
                Button {
                    entering = true
                } label: {
                    Text.shell("Yes")
                }
                .buttonStyle(.actionCapsule)
                .accessibilityLabel(Text.shell("Yes, I removed a device or replaced the copy"))
                .accessibilityIdentifier("native.sync.question.yes")
                LumenWorkButton {
                    await care.answerNo()
                } label: {
                    Text.shell("No").accessibilityLabel(Text.shell("No, I did not remove a device"))
                }
                .buttonStyle(.actionCapsule)
                .accessibilityIdentifier("native.sync.question.no")
            } header: {
                Text.shell("Sync is stopped")
            } footer: {
                Text.shell(
                    """
                    If you answer No, another device changed the records. Remove that device, and stop it in \
                    your Apple Account.
                    """
                )
            }
            .disabled(care.working)
        }

        private func pendingSection(_ pending: NativeSyncPendingRemoval) -> some View {
            Section {
                Text.shell("A device removal is not complete.")
                LumenWorkButton {
                    await care.continueRemoval()
                } label: {
                    Text.shell("Continue the removal")
                }
                .buttonStyle(.actionCapsule)
                .accessibilityIdentifier("native.sync.removal.continue")
                if !pending.stepSixStarted {
                    LumenWorkButton(role: .destructive) {
                        await care.cancelRemoval()
                    } label: {
                        Text.shell("Cancel the removal")
                    }
                    .buttonStyle(.actionCapsule)
                }
            }
            .disabled(care.working)
        }

        private func otherCopySection(_ copy: NativeSyncOtherCopy) -> some View {
            Section {
                Text.shell(NativeSyncCareText.otherCopy).accessibilityIdentifier("native.sync.otherCopy")
                LabeledContent {
                    Text(verbatim: copy.copyCheck.text).font(Font.allo(.body).monospacedDigit())
                } label: {
                    Text.shell("Copy check")
                }
                if care.joins(copy) {
                    Text.shell("Selected for the removal")
                } else {
                    Button {
                        care.join(copy)
                    } label: {
                        Text.shell("Yes")
                    }
                    .buttonStyle(.actionCapsule)
                    .accessibilityLabel(Text.shell("Yes, a device shows this copy check"))
                    .accessibilityIdentifier("native.sync.otherCopy.yes")
                    LumenWorkButton {
                        await care.refuse(copy)
                    } label: {
                        Text.shell("No").accessibilityLabel(Text.shell("No device shows this copy check"))
                    }
                    .buttonStyle(.actionCapsule)
                    .accessibilityIdentifier("native.sync.otherCopy.no")
                }
            } header: {
                Text.shell("Another copy in iCloud")
            }
            .disabled(care.working)
        }

        private var joiningSection: some View {
            Section {
                Text.shell(NativeSyncCareText.joining)
                LumenWorkButton {
                    await care.startRemoval()
                } label: {
                    Text.shell("Remove device")
                }
                .buttonStyle(.actionCapsule)
                .accessibilityIdentifier("native.sync.joining.remove")
            }
            .disabled(care.working || care.pending != nil)
        }

        @ViewBuilder private var noticeSection: some View {
            let shown = NativeSyncCareText.order.filter(notices.contains)
            if !shown.isEmpty {
                Section {
                    ForEach(shown, id: \.self) {
                        Text.shell(NativeSyncCareText.notice($0)).accessibilityIdentifier("native.sync.notice")
                    }
                    if shown.contains(where: NativeSyncCareText.writable.contains) {
                        LumenWorkButton {
                            await care.writeKeyRecords()
                        } label: {
                            Text.shell("Write the key records of this copy")
                        }
                        .buttonStyle(.actionCapsule)
                        .disabled(care.working)
                        .accessibilityIdentifier("native.sync.writeKeyRecords")
                    }
                } footer: {
                    Text.shell(NativeSyncCareText.appleAccount)
                }
            }
        }

        private var earlierSection: some View {
            Section {
                LabeledContent {
                    Text(care.earlierCopies, format: .number)
                } label: {
                    Text.shell("Earlier copies in iCloud")
                }
                Button(role: .destructive) {
                    deletingEarlier = true
                } label: {
                    Text.shell("Delete the earlier copies").lumenWorking(deletes)
                }
                .buttonStyle(.actionCapsule)
                .disabled(care.working)
                .accessibilityIdentifier("native.sync.deleteEarlier")
            }
            .confirmationDialog(
                Text.shell("Delete \(care.earlierCopies) earlier copies in iCloud?"), isPresented: $deletingEarlier
            ) {
                Button(role: .destructive) {
                    deletes = true
                    Task {
                        await care.deleteEarlierCopies()
                        deletes = false
                    }
                } label: {
                    Text.shell("Delete")
                }
            } message: {
                Text.shell("A device that is still in such a copy stops, and then needs the kit code or the kit.")
            }
        }
    }

    struct NativeSyncDeviceLabel: View {
        let device: NativeSyncDevice

        var body: some View {
            VStack(alignment: .leading, spacing: 4) {
                Text(verbatim: device.name)
                Text(verbatim: device.syncID.text).font(Font.allo(.footnote).monospacedDigit()).foregroundStyle(
                    Lumen.secondaryInk)
            }
        }
    }

    struct NativeSyncStartAgain: View {
        let care: NativeSyncCare
        @State private var confirming = false
        @State private var starts = false

        var body: some View {
            Section {
                Button(role: .destructive) {
                    confirming = true
                } label: {
                    Text.shell("Start again on this device").lumenWorking(starts)
                }
                .buttonStyle(.actionCapsule)
                .disabled(care.working)
                .accessibilityIdentifier("native.sync.startAgain")
            }
            .confirmationDialog(Text.shell("Start again on this device"), isPresented: $confirming) {
                Button(role: .destructive) {
                    starts = true
                    Task {
                        await care.startAgain()
                        starts = false
                    }
                } label: {
                    Text.shell("Start again")
                }
            } message: {
                Text.shell(NativeSyncCareText.startAgain)
            }
        }
    }

    struct NativeSyncEntrySheet: View {
        let care: NativeSyncCare
        @Environment(\.dismiss) private var dismiss
        @State private var text = ""

        var body: some View {
            NavigationStack {
                LumenForm {
                    Section {
                        TextField(text: $text, axis: .vertical) {
                            Text.shell("Kit or kit code").foregroundStyle(Lumen.secondaryInk)
                        }
                        .font(Font.allo(.body).monospacedDigit())
                        .textInputAutocapitalization(.characters).autocorrectionDisabled()
                        .accessibilityIdentifier("native.sync.entryText")
                    } footer: {
                        Text.shell("A kit that this device already used does not open a new copy.")
                    }
                    if let failure = care.failure { Text.shell(NativeSyncSettings.message(failure)) }
                }
                .lumenSheetTitle("sync.entry.title")
                .onAppear { care.clearFailure() }
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button {
                            dismiss()
                        } label: {
                            Text.shell("Cancel")
                        }
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button {
                            Task {
                                if await care.enter(text) { dismiss() }
                            }
                        } label: {
                            Text.shell("Enter")
                        }
                        .disabled(text.isEmpty || care.working)
                        .accessibilityIdentifier("native.sync.entryConfirm")
                    }
                }
            }
        }
    }
#endif
