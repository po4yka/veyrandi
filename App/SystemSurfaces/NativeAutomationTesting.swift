#if DEBUG
    import Foundation
    import Observation
    import VeyrandiApplication
    import VeyrandiCore

    @MainActor
    @Observable
    final class NativeAutomationCatalogSignal {
        static let shared = NativeAutomationCatalogSignal()
        static let requested = ProcessInfo.processInfo.arguments.contains("-native-test-catalog-signal")
        private(set) var spaceID: UUID?

        func written(spaceID: UUID) {
            guard Self.requested else { return }
            self.spaceID = spaceID
        }
    }

    @MainActor
    enum NativeAutomationTesting {
        private static var submitted = false
        private static var saved = false

        static func saveOnce(book: LedgerBook, namespace: UUID?) {
            guard !saved, namespace != nil,
                ProcessInfo.processInfo.arguments.contains("-native-test-record-action-save"),
                let day = SystemSurfaceDisplay.financialDay(Date(), timeZone: .current),
                let unit = book.units.first(where: \.metadata.state.isActive)
            else { return }
            saved = true
            let request = NativeAutomationEntryRequest(
                spaceID: book.spaceID.rawValue, kind: .expense, amountText: "7.25", currency: unit.currency.code,
                date: day, sourceUnitID: unit.id.rawValue, destinationUnitID: nil, categoryID: nil, note: "Action")
            Task {
                for _ in 0..<100 where NativeAutomationCatalogStore.read()?.spaceID != request.spaceID {
                    try? await Task.sleep(for: .milliseconds(100))
                }
                guard await RecordEntrySave.save(request) == .saved else { preconditionFailure("fixture: save") }
            }
        }

        static func submitOnce(book: LedgerBook, namespace: UUID?) {
            guard !submitted, namespace != nil,
                ProcessInfo.processInfo.arguments.contains("-native-test-record-action"),
                let day = SystemSurfaceDisplay.financialDay(Date(), timeZone: .current),
                let unit = book.units.first(where: \.metadata.state.isActive)
            else { return }
            submitted = true
            do {
                try NativeAutomationEntryInbox.shared.receive(
                    NativeAutomationEntryRequest(
                        spaceID: book.spaceID.rawValue, kind: .expense, amountText: "7.25",
                        currency: unit.currency.code, date: day,
                        sourceUnitID: unit.id.rawValue, destinationUnitID: nil, categoryID: nil, note: "Action"))
            } catch {
                preconditionFailure("fixture: \(error)")
            }
        }

        static func submitThenEnd() {
            guard ProcessInfo.processInfo.arguments.contains("-native-test-record-action-then-end") else { return }
            do {
                guard try NativeStoreConfiguration.current().isolatedNamespace != nil else { return }
            } catch {
                preconditionFailure("fixture: \(error)")
            }
            guard
                let catalog = NativeAutomationCatalogStore.read(),
                let account = catalog.items.first(where: { $0.kind == .account }),
                let unit = UUID(uuidString: account.id), let currency = account.currency
            else { return }
            do {
                try NativeAutomationEntryInbox.shared.receive(
                    NativeAutomationEntryRequest(
                        spaceID: catalog.spaceID, kind: .expense, amountText: "7.25", currency: currency,
                        date: catalog.day, sourceUnitID: unit, destinationUnitID: nil, categoryID: nil,
                        note: "Action"))
            } catch {
                preconditionFailure("fixture: \(error)")
            }
            exit(0)
        }
    }
#endif
