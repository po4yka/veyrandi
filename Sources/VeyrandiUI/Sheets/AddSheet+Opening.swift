#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    extension AddSheet {
        var openingPage: some View {
            Color.clear
                .lumenSheetGround()
                .navigationTitle(initial == nil ? Text.shell("New record") : Text(verbatim: ""))
                .toolbarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button(role: .cancel) {
                            leave()
                        } label: {
                            Label {
                                Text.shell("Cancel")
                            } icon: {
                                Image(systemName: "xmark")
                            }
                        }
                        .keyboardShortcut(.cancelAction)
                        .accessibilityIdentifier("native.entry.cancel")
                    }
                }
        }

        var travel: ScopedReference<AccountUnit>? {
            overview?.pendingTripID.flatMap {
                NativeTripTravel.unit($0, trips: overview?.value?.trips, book: ledger.book)
            }
        }

        func openAtOnce() {
            guard initial == nil, shell.reviewDraftID == nil, shell.droppedReceipt == nil, entry == nil,
                let date = today
            else { return }
            let session = NativeEntrySession(ledger: ledger, attachments: attachmentStore)
            session.startAtOnce(
                date: date, locale: locale, mode: .amountFirst, tripID: overview?.pendingTripID, travel: travel)
            entry = session
            openForm()
        }

        func finishOpeningAtOnce() async {
            appliedOpeningDefault = true
            if let date = today,
                await entry?.finishStart(
                    date: date, locale: locale, followsDateMode: shell.addDate == nil, travel: travel) == false
            {
                form = false
            }
            finishOpening()
        }

        func openDroppedReceipt() async -> Bool {
            guard initial == nil, let dropped = shell.takeDroppedReceipt() else { return false }
            await entry?.loadDrafts()
            await openDropped(dropped)
            return true
        }

        private func openDropped(_ receipt: ShellDroppedReceipt) async {
            finishOpening()
            guard let date = today else { return }
            switch receipt {
            case .image(let data):
                startCapture(.receipt)
                await capture?.loadDefaults()
                capture?.readImage(data, crop: .full, today: date, locale: locale)
            case .pdf(let data, let name):
                startCapture(.document)
                let file: URL
                do {
                    file = try NativeDroppedFile.write(data, name: name)
                } catch {
                    NativeFailureLog.record("write dropped receipt", error)
                    capture?.fail(.unreadable)
                    return
                }
                droppedFile = file
                await capture?.loadDefaults()
                capture?.readFile(file, today: date, locale: locale)
            case .failed(let reason):
                startCapture(.receipt)
                capture?.fail(reason)
            }
        }

        func removeDroppedFile() {
            guard droppedFile != nil else { return }
            droppedFile = nil
            NativeDroppedFile.clearFolder()
        }

        func finishOpening() {
            if !form { formIsRoot = false }
            opening = false
        }
    }
#endif
