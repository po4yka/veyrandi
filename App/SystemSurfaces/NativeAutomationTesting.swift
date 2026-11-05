#if DEBUG
    import Foundation
    import VeyrandiApplication
    import VeyrandiCore

    /// XCUITest cannot start Shortcuts, so an isolated UI-test store can submit one Record request to the real inbox.
    @MainActor
    enum NativeAutomationTesting {
        private static var submitted = false

        static func submitOnce(book: LedgerBook, namespace: UUID?) {
            guard !submitted, namespace != nil,
                ProcessInfo.processInfo.arguments.contains("-native-test-record-action"),
                let day = SystemSurfaceDisplay.financialDay(Date(), timeZone: .current),
                let unit = book.units.first(where: \.metadata.state.isActive)
            else { return }
            submitted = true
            NativeAutomationEntryInbox.shared.receive(
                NativeAutomationEntryRequest(
                    spaceID: book.spaceID.rawValue, kind: .expense, amountText: "7.25", currency: unit.currency.code,
                    date: day,
                    sourceUnitID: unit.id.rawValue, destinationUnitID: nil, categoryID: nil, note: "Action"))
        }
    }
#endif
