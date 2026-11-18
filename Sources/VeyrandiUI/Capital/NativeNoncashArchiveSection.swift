#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// The archive of a noncash position. Net worth stops counting it from the chosen date; its valuations stay.
    struct NativeNoncashArchiveSection: View {
        let position: NoncashPosition
        let day: FinancialDate
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(NativeLedgerSession.self) private var ledger
        @State private var date: Date?
        @State private var confirming = false
        @State private var failed = false

        var body: some View {
            Section {
                if let archived = position.archivedOn, let shown = NativeFinancialDay.display(archived) {
                    Text.shell("Archived on \(shown.formatted(.dateTime.day().month().year()))")
                        .accessibilityIdentifier("native.noncash.archived")
                } else if let first = position.firstDate.flatMap(NativeFinancialDay.display),
                    let last = NativeFinancialDay.display(day)
                {
                    DatePicker(
                        // A valuation synced from a time zone ahead can be dated after today here.
                        selection: .init(get: { date ?? last }, set: { date = $0 }), in: min(first, last)...last,
                        displayedComponents: .date
                    ) {
                        Text.shell("Archive date")
                    }
                    .accessibilityIdentifier("native.noncash.archive.date")
                    Button(role: .destructive) {
                        confirming = true
                    } label: {
                        Text.shell("Archive")
                    }
                    .disabled(ledger.isSaving || ledger.isLoading)
                    .accessibilityIdentifier("native.noncash.archive").nativeWriteControl()
                    .confirmationDialog(
                        Text.shell(
                            "Net worth stops counting this position from the archive date. Its valuations stay."),
                        isPresented: $confirming, titleVisibility: .visible
                    ) {
                        Button(role: .destructive) {
                            Task { await archive(on: date ?? last) }
                        } label: {
                            Text.shell("Archive")
                        }
                        .accessibilityIdentifier("native.noncash.archive.confirm")
                    }
                    if failed {
                        Text.shell("Changes were not saved").accessibilityIdentifier("native.noncash.archive.failure")
                    }
                }
            }
        }

        private func archive(on chosen: Date) async {
            guard let read = ledger.financialRead, let archiveDay = NativeFinancialDay.from(chosen) else {
                failed = true
                return
            }
            let instant = NativeFinancialDay.instant(referenceDate)
            do {
                let prepared = try NativeNoncashArchivePreparation.prepare(
                    position: position.id, on: archiveDay, cutoff: day, read: read, deviceID: ledger.deviceID,
                    operationID: UUID(), at: instant)
                failed = await !ledger.commitOnce(prepared.command, expectedBasis: prepared.expectedBasis, at: instant)
            } catch {
                failed = true
            }
        }
    }
#endif
