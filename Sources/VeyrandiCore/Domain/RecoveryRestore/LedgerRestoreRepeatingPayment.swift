extension LedgerRestoreMapper {
    func repeatingPaymentPlan(_ value: RepeatingPaymentPlan) throws -> RepeatingPaymentPlan {
        let terms = try value.terms.map { entry in
            let recurrence = entry.recurrence.terms
            return try RepeatingPaymentTerms(
                recurrence: .init(
                    terms: .init(
                        id: id(recurrence.id), metadata: metadata(recurrence.metadata),
                        effective: recurrence.effective, settings: recurrence.settings, pauses: recurrence.pauses),
                    anchor: entry.recurrence.anchor),
                amount: entry.amount, isEstimate: entry.isEstimate, account: reference(entry.account),
                category: entry.category.map(reference), note: entry.note)
        }
        return try .init(
            payment: .init(
                id: id(value.payment.id), metadata: metadata(value.payment.metadata),
                direction: value.payment.direction,
                rule: reference(value.payment.rule), lastDay: value.payment.lastDay),
            rule: .init(
                id: id(value.rule.id), metadata: metadata(value.rule.metadata), name: value.rule.name,
                terms: value.rule.terms.map(reference)),
            terms: terms,
            overrides: value.overrides.map {
                try .init(
                    key: occurrenceKey($0.key), dueDate: $0.dueDate, skipped: $0.skipped, amount: $0.amount)
            },
            occurrences: value.occurrences.map {
                try .init(
                    id: id($0.id), metadata: metadata($0.metadata), key: occurrenceKey($0.key),
                    outcome: occurrenceOutcome($0.outcome))
            },
            obligations: value.obligations.map {
                try .init(id: id($0.id), metadata: metadata($0.metadata), terms: $0.terms)
            },
            coverage: value.coverage.map {
                try .init(
                    id: id($0.id), metadata: metadata($0.metadata), obligation: reference($0.obligation),
                    actualComponent: reference($0.actualComponent),
                    amounts: .init(
                        obligationMoney: $0.amounts.obligationMoney, actualMoney: $0.amounts.actualMoney,
                        exchangeRate: $0.amounts.exchangeRate.map(rate)))
            })
    }

    private func occurrenceKey(_ value: OccurrenceKey) throws -> OccurrenceKey {
        try .init(rule: reference(value.rule), terms: reference(value.terms), slot: value.slot)
    }

    private func occurrenceOutcome(_ value: OccurrenceOutcome) throws -> OccurrenceOutcome {
        switch value {
        case .obligation(let value): try .obligation(reference(value))
        case .actual(let value): try .actual(reference(value))
        case .pending, .skipped, .draft, .prepared, .failed:
            throw DomainValidationError.invalidValue("repeating payment outcome")
        }
    }
}
