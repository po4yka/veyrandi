extension FinancialReportQuery {
    func candidates(in ledger: LedgerBook) -> [LedgerEvent] {
        let matches =
            dateBasis == .financial
            ? ledger.events(in: period)
            : ledger.events.filter {
                $0.dates.day(for: dateBasis).map(period.contains) ?? true
            }
        guard !selection.accounts.isEmpty || !selection.units.isEmpty else { return matches }
        let units = Set(
            ledger.units.filter { unit in
                (selection.accounts.isEmpty || selection.accounts.contains(unit.account))
                    && (selection.units.isEmpty
                        || selection.units.contains(.init(spaceID: ledger.spaceID, id: unit.id)))
            }.map(\.id))
        return matches.filter { event in event.movements.contains { units.contains($0.accountUnit.id) } }
    }
}

extension FinancialReportRead {
    public init(context: FinancialCalculationContext, ledger: LedgerBook, query: FinancialReportQuery) throws {
        guard context.basis.spaceID == ledger.spaceID, context.basis.storeGeneration == ledger.generation else {
            throw DomainValidationError.conflict
        }
        var events = query.candidates(in: ledger)
        var included = Set(events.map(\.id))
        for event in events {
            let annotations = event.content.annotations
            if let deposit = annotations.settles, included.insert(deposit.id).inserted,
                let source = ledger.event(id: deposit.id)
            {
                events.append(source)
            }
            for link in annotations.refundLinks {
                guard let id = link.purchase?.id, let position = ledger.index.components[id] else { continue }
                let purchase = ledger.eventRows[position]
                if included.insert(purchase.id).inserted { events.append(purchase) }
            }
        }
        let capture = try context.capturingLedger(FinancialLedgerCapture.records(ledger, events: events))
        self.source = .init(context: capture, ledger: ledger)
        self.query = query
        self.associations = .init()
    }
}
