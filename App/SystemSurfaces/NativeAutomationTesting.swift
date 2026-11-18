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

        /// `-native-test-record-action-then-end` sends one Record request for the book of the action catalog, then
        /// ends the app before any book opens, as iOS can end an app that an action opened.
        static func submitThenEnd() {
            // Only with the isolated test store: the hook must never send a request for a personal book.
            guard ProcessInfo.processInfo.arguments.contains("-native-test-record-action-then-end"),
                (try? NativeStoreConfiguration.current())?.isolatedNamespace != nil,
                let catalog = NativeAutomationCatalogStore.read(),
                let account = catalog.items.first(where: { $0.kind == .account }),
                let unit = UUID(uuidString: account.id), let currency = account.currency
            else { return }
            NativeAutomationEntryInbox.shared.receive(
                NativeAutomationEntryRequest(
                    spaceID: catalog.spaceID, kind: .expense, amountText: "7.25", currency: currency,
                    date: catalog.day, sourceUnitID: unit, destinationUnitID: nil, categoryID: nil, note: "Action"))
            exit(0)
        }
    }
#endif
