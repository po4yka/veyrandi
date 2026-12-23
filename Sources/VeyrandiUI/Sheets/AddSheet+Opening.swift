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
            guard initial == nil, shell.reviewDraftID == nil, entry == nil, let date = today else { return }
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

        func finishOpening() {
            if !form { formIsRoot = false }
            opening = false
        }
    }
#endif
