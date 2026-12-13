import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

extension NativeAgentFixture {
    func populateReadSections(unit: AccountUnit) async throws {
        let metadata = try RecordMetadata(spaceID: space, createdAt: Self.instant)
        let source = try await repository.read(spaceID: space)
        let balance = try Money("500", currency: .eur)
        let reconciliation = try Reconciliation(
            metadata: metadata,
            basis: .init(
                unit: unit, cutoff: today, statement: balance, ledger: balance,
                ledgerGeneration: source.ledger.generation))
        let reconciled = try await repository.commit(
            LedgerCommand(
                identity: .init(payloadDigest: "reconcile"), operations: [.reconciliation(reconciliation)],
                authorDeviceID: Self.device),
            expectedBasis: source.basis, at: Self.instant)
        let operations = try catalogEntries(metadata) + capitalEntries(metadata) + planningEntries(metadata)
        let stored = try await repository.commit(
            LedgerCommand(
                identity: .init(payloadDigest: "read sections"), operations: operations, authorDeviceID: Self.device),
            expectedBasis: reconciled.read.basis, at: Self.instant)
        let input = try NativeRepeatingPaymentInput(
            spaceID: space, name: "Rent", amount: Money("100", currency: .eur), isEstimate: false,
            account: .init(spaceID: space, id: unit.id), category: nil, note: nil,
            schedule: .monthly(every: 1, day: today.day), missingDay: .lastValidDay,
            start: today, timeZoneIdentifier: "UTC")
        let payment = try NativeOccurrenceCommands.save(
            input, read: stored.read, stamp: .init(operationID: UUID(), deviceID: Self.device, instant: Self.instant))
        let scheduled = try await repository.commit(
            payment.command, expectedBasis: payment.expectedBasis, at: Self.instant)
        let cutoff = try #require(try DomainTimeZone.day(of: Self.instant, in: "UTC"))
        let prepared = try NativeSubscriptionPreparation.prepare(
            .init(
                proposed: subscription(metadata, from: cutoff), original: nil, operationID: UUID(), cutoff: cutoff,
                timeZoneIdentifier: "UTC"),
            read: scheduled.read, deviceID: Self.device, at: Self.instant)
        _ = try await repository.commit(prepared.command, expectedBasis: prepared.expectedBasis, at: Self.instant)
    }

    private func catalogEntries(_ metadata: RecordMetadata) throws -> [LedgerCommandOperation] {
        let tag = try Tag(metadata: metadata, name: "Work")
        let place = try Place(metadata: metadata, name: "Cafe")
        let payee = try Counterparty(metadata: metadata, name: "Local store", roles: [.merchant])
        let rule = try ClassificationRule(
            metadata: metadata, rank: 10, conditions: [.counterparty(.init(spaceID: space, id: payee.id))],
            action: .init(tags: [.init(spaceID: space, id: tag.id)]))
        let template = try EntryTemplate(
            metadata: metadata, name: "Daily coffee", currency: .eur, candidate: .init(purpose: .expense))
        return [.tag(tag), .place(place), .counterparty(payee), .rule(rule), .template(template)]
    }

    private func capitalEntries(_ metadata: RecordMetadata) throws -> [LedgerCommandOperation] {
        let debt = try Debt(
            metadata: metadata,
            definition: .init(name: "Loan", direction: .owed, principal: Money("100", currency: .eur)))
        let plan = try DebtPlan(debt: debt, opened: today, policy: .init(accrual: .interestFree))
        let asset = try Asset(
            metadata: metadata,
            definition: .init(name: "Fund", kind: .share, unitName: "shares", quantityPrecision: 2))
        let cost = try Money("100", currency: .eur)
        let position = try AssetPosition(
            metadata: metadata, asset: .init(spaceID: space, id: asset.id),
            basis: .init(quantity: .init("10"), ownership: .one, cost: cost, asOf: today, costPolicy: .fifo))
        let lot = try CostLot(
            metadata: metadata, position: .init(spaceID: space, id: position.id),
            basis: .init(acquired: today, quantity: .init("10"), cost: cost))
        let holding = try InvestmentHoldingPlan(position: position, costCurrency: .eur, records: .init(lots: [lot]))
        let item = try NoncashPosition(
            metadata: metadata, definition: .init(name: "Bicycle", direction: .asset),
            valuations: [.init(date: today, value: cost, source: "Estimate", recordedAt: Self.instant)])
        let snapshot = try CapitalSnapshot(
            metadata: metadata, date: today, origin: .saved, currency: .eur, assets: nil, liabilities: nil,
            netWorth: Money("600", currency: .eur), estimates: .exact)
        return try [
            .debt(plan), .investmentAsset(.init(asset: asset)), .investmentHolding(holding),
            .noncashPosition(item), .capitalSnapshot(snapshot),
        ]
    }

    private func planningEntries(_ metadata: RecordMetadata) throws -> [LedgerCommandOperation] {
        let amount = try Money("150", currency: .eur)
        let budget = try Budget(
            metadata: metadata, definition: .init(name: "Food", mode: .expenseLimit, currency: .eur))
        let plan = try BudgetPlan.make(
            budget: budget,
            schedule: .init(
                anchor: today, cycle: .weeks(2), horizon: .init(start: today, end: today.adding(days: 27)),
                limit: amount, rollover: .init()))
        let target = try FundingTarget(
            metadata: metadata, name: "Trip", definition: .init(purpose: .goal, target: amount))
        let goal = try SavingsGoal(metadata: metadata, target: .init(spaceID: space, id: target.id))
        return [.budget(plan), .fundingTarget(target), .goal(goal)]
    }

    private func subscription(_ metadata: RecordMetadata, from start: FinancialDate) throws -> SubscriptionPlan {
        let horizon = try FinancialDateRange(start: start, end: start.adding(days: 364))
        let recurrence = try RecurrenceTerms(
            metadata: metadata, effective: horizon,
            settings: .init(
                schedule: .yearly(every: 1, month: start.month, day: start.day),
                clock: .init(timeZoneIdentifier: "UTC")))
        let rule = try RecurrenceRule(
            metadata: metadata, name: "Annual service", terms: [.init(spaceID: space, id: recurrence.id)])
        let service = try Subscription(
            metadata: metadata, name: rule.name, recurrence: .init(spaceID: space, id: rule.id))
        let price = try Money("120", currency: .eur)
        let terms = try SubscriptionTerms(
            metadata: metadata, subscription: .init(spaceID: space, id: service.id),
            effective: horizon, currency: .eur, charge: .init(low: price, target: price, high: price))
        return try .init(
            subscription: service, rule: rule, recurrences: [.init(terms: recurrence, anchor: start)],
            terms: [terms], access: [], reportingCurrency: .eur, horizon: horizon)
    }
}
