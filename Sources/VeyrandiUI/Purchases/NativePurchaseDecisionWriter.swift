#if os(iOS)
    import Foundation
    import VeyrandiApplication
    import VeyrandiCore

    extension NativePurchaseSession {
        /// Saves a decision with its plan. The plan saves first, so a failed decision save leaves a plan that a retry
        /// finds and keeps, and never a decision that names no plan. A retry links a record and uses held money once.
        func save(
            _ wait: NativePurchaseWait, installment: NativePlan? = nil, life: NativeLifeSession?,
            ledger: NativeLedgerSession, referenceDate: Date?
        ) async -> Bool {
            guard let life, let read = ledger.financialRead, let today = NativeFinancialDay.current(referenceDate)
            else { return false }
            let instant = NativeFinancialDay.instant(referenceDate)
            let context = NativePlanFundingContext(
                cutoff: today, timeZoneIdentifier: TimeZone.current.identifier, deviceID: ledger.deviceID, at: instant)
            var command: LedgerCommand?
            let planSaved = await life.update { book in
                if let installment { try NativePurchasePlans.adopt(installment, in: &book, at: instant) }
                command = try NativePurchasePlans.sync(wait, in: &book, read: read, context: context)
            }
            guard planSaved else { return false }
            if let command, await !ledger.commitOnce(command, expectedBasis: read.basis, at: instant) { return false }
            return await update { book in
                if let index = book.waits.firstIndex(where: { $0.id == wait.id }) {
                    book.waits[index] = wait
                } else {
                    book.waits.append(wait)
                }
            }
        }

        /// Applies a change to a stored wait and saves it with its plan.
        func change(
            _ id: UUID, life: NativeLifeSession?, ledger: NativeLedgerSession, referenceDate: Date?,
            _ edit: (inout NativePurchaseWait) throws -> Void
        ) async -> Bool {
            guard var wait = book.waits.first(where: { $0.id == id }), (try? edit(&wait)) != nil else { return false }
            return await save(wait, life: life, ledger: ledger, referenceDate: referenceDate)
        }
    }
#endif
