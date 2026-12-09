public import VeyrandiCore

extension NativeOccurrenceAgenda {
    public static func linkCandidatesIfAvailable(
        for occurrence: NativeOccurrence, in book: LedgerBook
    ) -> [NativeOccurrenceLinkCandidate] {
        do {
            return try linkCandidates(for: occurrence, in: book)
        } catch {
            return []
        }
    }

    public static func paymentsIfAvailable(
        of event: EntityID<LedgerEvent>, in book: LedgerBook
    ) -> [NativeRecordOccurrenceLink] {
        do {
            return try payments(of: event, in: book)
        } catch {
            return []
        }
    }
}

extension NativeOccurrenceAgenda {
    public static func occurrenceIfAvailable(
        plan id: EntityID<RepeatingPayment>, slot: FinancialDate, in book: LedgerBook, asOf: FinancialDate
    ) -> NativeOccurrence? {
        do {
            return try occurrence(plan: id, slot: slot, in: book, asOf: asOf)
        } catch {
            return nil
        }
    }
}

extension NativeOccurrenceApproval {
    public static func receiptIfAvailable(
        of prepared: NativeOccurrencePrepared, before: LedgerBook, after: FinancialEngineRead
    ) -> Self? {
        do {
            return try receipt(of: prepared, before: before, after: after)
        } catch {
            return nil
        }
    }
}

extension NativeOccurrenceAgenda {
    public static func rulesIfAvailable(in book: LedgerBook, asOf: FinancialDate) -> [NativeRepeatingPaymentRow] {
        do {
            return try rules(in: book, asOf: asOf)
        } catch {
            return []
        }
    }

    public static func upcomingIfAvailable(
        of row: NativeRepeatingPaymentRow, in book: LedgerBook, asOf today: FinancialDate
    ) -> [NativeOccurrence] {
        guard let near = today.addingDaysIfInRange(-31), let far = today.addingDaysIfInRange(92),
            let first = today.addingDaysIfInRange(-400), let last = today.addingDaysIfInRange(800)
        else { return [] }
        let values: [NativeOccurrence]
        do {
            values = try occurrences(in: book, window: FinancialDateRange(start: first, end: last), asOf: today)
        } catch {
            return []
        }
        return values.filter { value in
            guard value.plan == row.id else { return false }
            return (value.dueDate >= near && value.dueDate <= far) || value.id == row.next?.id
                || (value.isOpen && value.dueDate < today) || (value.isOpen && value.dueDate != value.slot)
        }
    }
}

extension NativeOccurrenceCommands {
    public static func editInputIfAvailable(
        _ id: EntityID<RepeatingPayment>, in book: LedgerBook
    ) -> NativeRepeatingPaymentInput? {
        do {
            return try editInput(id, in: book)
        } catch {
            return nil
        }
    }
}

extension NativeOccurrenceCommands {
    public static func undoApprovalCommandIfAvailable(
        _ approval: NativeOccurrenceApproval, read: FinancialEngineRead, stamp: NativeOccurrenceStamp
    ) -> LedgerCommand? {
        do { return try undoApproval(approval, read: read, stamp: stamp).command } catch { return nil }
    }
}
