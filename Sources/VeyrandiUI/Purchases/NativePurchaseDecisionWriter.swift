#if os(iOS)
    import Foundation
    import VeyrandiApplication
    import VeyrandiCore

    extension NativePurchaseSession {
        func save(
            _ wait: NativePurchaseWait, installment: NativePlan? = nil, life: NativeLifeSession?,
            ledger: NativeLedgerSession, referenceDate: Date?
        ) async -> Bool {
            await holdingSave {
                await saveNow(wait, installment: installment, life: life, ledger: ledger, referenceDate: referenceDate)
            }
        }

        private func saveNow(
            _ wait: NativePurchaseWait, installment: NativePlan?, life: NativeLifeSession?,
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

        func change(
            _ id: UUID, life: NativeLifeSession?, ledger: NativeLedgerSession, referenceDate: Date?,
            _ edit: (inout NativePurchaseWait) throws -> Void
        ) async -> Bool {
            guard var wait = book.waits.first(where: { $0.id == id }) else { return false }
            do {
                try edit(&wait)
            } catch {
                NativeFailureLog.record("purchase decision edit", error)
                return false
            }
            return await save(wait, life: life, ledger: ledger, referenceDate: referenceDate)
        }
    }
#endif
