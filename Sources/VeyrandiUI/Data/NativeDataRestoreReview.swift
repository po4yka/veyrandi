#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeDataRestoreReview: View {
        let session: NativeDataRestoreSession
        let review: NativeReviewedLocalRestore
        @Binding var askDiscard: Bool
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        var body: some View {
            Section {
                Text.shell("Review private copies").accessibilityIdentifier("native.data.restore.scope")
                LabeledContent {
                    Text(review.archive.capturedAt, format: .dateTime.year().month().day().hour().minute().second())
                        .foregroundStyle(Color.primary)
                } label: {
                    Text.shell("Backup captured")
                }
                .accessibilityIdentifier("native.data.restore.capturedAt")
                copiedFacts
                safeguards
                if session.unknown {
                    Text.shell(
                        "The restore outcome is unknown. Check the original result before starting another restore."
                    )
                    Button {
                        Task { await session.checkOriginalResult() }
                    } label: {
                        Text.shell("Check original result")
                    }
                    .buttonStyle(.actionCapsule)
                    .accessibilityIdentifier("native.data.restore.check")
                }
                Button {
                    Task { _ = await session.accept() }
                } label: {
                    Text.shell(session.failed ? "Retry original restore" : "Restore private copies")
                }
                .buttonStyle(.actionCapsule)
                .accessibilityIdentifier("native.data.restore.confirm")
                Button {
                    askDiscard = true
                } label: {
                    Text.shell("Discard review")
                }
                .buttonStyle(.actionCapsule)
            }
            .disabled(session.isBusy || !session.canDisclose)
        }
        private var copiedFacts: some View {
            ForEach(Array(review.destinations.enumerated()), id: \.element.book.spaceID) { index, destination in
                if hidden {
                    Text("Local space \(index + 1)", bundle: .module).font(Font.allo(.body, weight: .medium))
                } else {
                    Text(verbatim: destination.book.name).font(Font.allo(.body, weight: .medium))
                }
                if let snapshot = review.archive.books.first(where: {
                    $0.source.basis.spaceID == destination.sourceSpaceID
                }) {
                    NativeDataRestoreRetainedFacts(snapshot: snapshot)
                    ForEach(snapshot.source.ledger.openings, id: \.id) { opening in
                        openingFacts(opening, book: snapshot.source.ledger)
                    }
                }
            }
        }
        @ViewBuilder private func openingFacts(_ opening: AccountOpening, book: LedgerBook) -> some View {
            if let unit = book.units.first(where: { $0.id == opening.accountUnit.id }) {
                let account = book.accounts.first(where: { $0.id == unit.account.id })
                VStack(alignment: .leading, spacing: 8) {
                    Text(
                        verbatim: hidden
                            ? Localizer(locale: locale)("Account")
                            : account?.name ?? Localizer(locale: locale)("Unavailable"))
                    LabeledContent {
                        Text(verbatim: unit.currency.code).foregroundStyle(Color.primary)
                    } label: {
                        Text.shell("Currency")
                    }
                    if let date = NativeFinancialDay.display(opening.date) {
                        LabeledContent {
                            Text(date, style: .date).foregroundStyle(Color.primary)
                        } label: {
                            Text.shell("Date")
                        }
                    }
                    LabeledContent {
                        if hidden {
                            Text.shell("Amounts are hidden").foregroundStyle(Color.primary)
                        } else {
                            Text(verbatim: Localizer(locale: locale).money(opening.amount)).monospacedDigit()
                                .foregroundStyle(Color.primary)
                        }
                    } label: {
                        Text.shell("Opening balance")
                    }
                }
                .accessibilityElement(children: .contain)
                .accessibilityIdentifier("native.data.restore.opening.\(opening.id.rawValue.uuidString)")
            }
        }

        private var safeguards: some View {
            Group {
                Text.shell("This creates private local spaces. Existing records and backup files are kept.")
                Text.shell(
                    "Original drafts, analysis, pending changes and personal settings are retained as source history.")
                Text.shell("Imported pending actions stay inactive.")
                Text.shell("Authentication, permissions and provider connections are not restored.")
            }
        }

    }
    struct NativeDataRestoreResult: View {
        let session: NativeDataRestoreSession
        let accepted: NativeLocalRestoreAcceptance
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        var body: some View {
            Section {
                Text.shell("Restore saved").accessibilityIdentifier("native.data.restore.saved")
                ForEach(accepted.receipt.destinations, id: \.book.spaceID) { destination in
                    Text(verbatim: hidden ? Localizer(locale: locale)("Local space") : destination.book.name)
                }
                Text.shell("The original backup and existing local spaces are kept.")
                Button {
                    Task { await session.openAccepted() }
                } label: {
                    Text.shell("Open restored space")
                }
                .buttonStyle(.actionCapsule)
                .disabled(session.isBusy || !session.canDisclose)
                .accessibilityIdentifier("native.data.restore.openAccepted")
            }
        }
    }
    struct NativeDataRestoreHistory: View {
        let results: [NativeLocalRestoreLookup]
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        var body: some View {
            Section {
                ForEach(Array(results.enumerated()), id: \.offset) { _, result in
                    switch result {
                    case .accepted(let receipt):
                        VStack(alignment: .leading) {
                            Text.shell("Restore saved")
                            Text(verbatim: receipt.operationID.uuidString).font(Font.allo(.footnote))
                            ForEach(receipt.destinations, id: \.book.spaceID) {
                                Text(
                                    verbatim: hidden ? Localizer(locale: locale)("Local space") : $0.book.name)
                            }
                        }
                    case .deleted(let receipt):
                        VStack(alignment: .leading) {
                            Text.shell("Restored space removed")
                            Text(verbatim: receipt.operationID.uuidString).font(Font.allo(.footnote))
                        }
                    }
                }
            } header: {
                Text.shell("Previous restore results")
            }
        }
    }
#endif
