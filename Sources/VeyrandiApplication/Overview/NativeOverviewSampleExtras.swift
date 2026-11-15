public import Foundation
public import VeyrandiCore

/// The first foreign-currency account of the example book, its manual rate, the budget, the repeating payments and the
/// month-end Capital history. Each part is committed as its own phase through the normal accepted commands.
extension NativeOverviewSampleLedger {
    static let lariPhase = 5
    static let budgetPhase = 6
    static let paymentPhase = 7  // 7, 8 and 9
    static let historyPhase = 10

    var lariUnit: AccountUnit {
        get throws {
            try .init(
                id: .init(id(402)), metadata: metadata,
                account: .init(spaceID: dataset.scope.spaceID, id: .init(id(401))), currency: .gel)
        }
    }

    /// The Lari account stays out of liquid funding, which has no foreign-currency rate. It holds ₾2,350.00
    /// after one purchase of ₾150.71 on 22 Sep.
    func lariOperations() throws -> [LedgerCommandOperation] {
        let account = try Account(
            id: .init(id(401)), metadata: metadata, name: "Lari account", type: .bank,
            inclusion: .init(liquidFunding: false))
        let unit = try lariUnit
        let opening = try AccountOpening(
            id: .init(id(403)), metadata: metadata, unit: unit, amount: Money("2500.71", currency: .gel),
            date: date(4, 1))
        let amount = try Money("150.71", currency: .gel)
        let component = try EventComponent(id: .init(id(404)), metadata: metadata, purpose: .expense, amount: amount)
        let reference = ScopedReference<EventComponent>(spaceID: dataset.scope.spaceID, id: component.id)
        let movement = try AccountMovement(
            id: .init(id(405)), metadata: metadata, component: reference, unit: unit, amount: amount.negated())
        let split = try ClassificationSplit(
            id: .init(id(406)), metadata: metadata, component: reference, amount: amount,
            category: .init(spaceID: dataset.scope.spaceID, id: .init(id(11))))
        let event = try LedgerEvent(
            id: .init(id(407)), metadata: metadata,
            dates: .init(financialDate: date(9, 22), recordedAt: dataset.referenceInstant),
            content: .init(components: [component], movements: [movement], classifications: [split]))
        return [.account(account), .unit(unit), .opening(opening), .event(event)]
    }

    /// The manual rate that converts the Lari account to the reporting currency. It dates from the opening day, so
    /// every later day uses it.
    func lariRate() throws -> NativeManualRateFact {
        try .init(
            basis: .manual(
                pair: .init(source: .gel, destination: .eur), rate: "0.35", date: date(4, 1),
                observedAt: dataset.referenceInstant, id: .init(id(408))))
    }

    /// The monthly expense limit with the three envelopes of the mockup.
    func budgetInput() throws -> (NativeBudgetInput, NativeBudgetAmounts) {
        let envelopes: [(Int, Int, String)] = [(411, 11, "250"), (412, 12, "120"), (413, 13, "30")]
        let input = try NativeBudgetInput(
            restoringBudgetID: .init(id(410)), operationID: phaseID(Self.budgetPhase), spaceID: dataset.scope.spaceID,
            original: nil, name: "Monthly budget", currency: .eur, anchor: date(9, 1), horizonEnd: date(12, 31),
            cycle: .months(1), rollover: .none,
            envelopes: envelopes.map { .init(ruleID: .init(id($0.0)), categoryID: .init(id($0.1))) })
        var limits: [EntityID<BudgetRule>: Money] = [:]
        for envelope in envelopes { limits[.init(id(envelope.0))] = try Money(envelope.2, currency: .eur) }
        return (input, try .init(limit: Money("400", currency: .eur), envelopes: limits))
    }

    /// Weekly groceries, rent and the gym, paid from the Everyday account.
    func repeatingPayment(_ index: Int) throws -> NativeRepeatingPaymentInput {
        let names = ["Weekly groceries", "Rent", "Gym"]
        let amounts = ["45", "702", "35"]
        let categories = [11, 10, 15]
        let schedules: [RecurrenceSchedule] = [
            .weekly(every: 1, weekdays: [6]), .monthly(every: 1, day: 1), .monthly(every: 1, day: 5),
        ]
        let starts = [try date(9, 26), try date(10, 1), try date(10, 5)]
        var input = NativeRepeatingPaymentInput(
            spaceID: dataset.scope.spaceID, name: names[index], amount: try Money(amounts[index], currency: .eur),
            isEstimate: false, account: .init(spaceID: dataset.scope.spaceID, id: everydayUnit.id),
            category: .init(spaceID: dataset.scope.spaceID, id: .init(id(categories[index]))), note: nil,
            schedule: schedules[index], missingDay: .lastValidDay, start: starts[index], timeZoneIdentifier: "UTC")
        input.id = .init(id(420 + index))
        return input
    }

    /// Month-end net worth from March to August. The figures come from the mockup trend. From April, the assets also
    /// hold the Lari account at the manual rate: ₾2,500.71 × 0.35 = €875.25.
    func historySnapshots() throws -> [CapitalSnapshot] {
        let rows: [(month: Int, assets: String, liabilities: String)] = [
            (3, "9470", "2520"), (4, "10725.25", "2370"), (5, "11085.25", "2220"),
            (6, "11365.25", "2070"), (7, "11555.25", "1920"), (8, "11778.47", "1920"),
        ]
        return try rows.enumerated().map { index, row in
            let assets = try Money(row.assets, currency: .eur)
            let liabilities = try Money(row.liabilities, currency: .eur)
            return try CapitalSnapshot(
                id: .init(id(430 + index)), metadata: metadata, date: date(row.month + 1, 1).adding(days: -1),
                origin: .monthEnd, currency: .eur, assets: assets, liabilities: liabilities,
                netWorth: assets.subtracting(liabilities))
        }
    }
}

extension NativeOverviewSampleDataset {
    /// Commits the Lari, budget, payment and history phases. Each phase that the book already holds is skipped, so the
    /// seed can run again safely.
    func seedExtras(
        _ read: FinancialEngineRead, data: NativeOverviewSampleLedger, repository: any LedgerRepository
    ) async throws -> FinancialEngineRead {
        var read = read
        if !data.hasPhase(NativeOverviewSampleLedger.lariPhase, in: read) {
            let command = try data.command(
                operations: data.lariOperations(), phase: NativeOverviewSampleLedger.lariPhase)
            read = try await repository.commit(command, expectedBasis: read.basis, at: referenceInstant).read
        }
        if !data.hasPhase(NativeOverviewSampleLedger.budgetPhase, in: read) {
            let (input, amounts) = try data.budgetInput()
            let prepared = try NativeBudgetPreparation.prepare(
                input, amounts: amounts, read: read, deviceID: deviceID, at: referenceInstant)
            read = try await repository.commit(
                prepared.command, expectedBasis: prepared.expectedBasis, at: referenceInstant
            ).read
        }
        for index in 0..<3 where !data.hasPhase(NativeOverviewSampleLedger.paymentPhase + index, in: read) {
            let prepared = try NativeOccurrenceCommands.save(
                data.repeatingPayment(index), read: read,
                stamp: .init(
                    operationID: data.phaseID(NativeOverviewSampleLedger.paymentPhase + index), deviceID: deviceID,
                    instant: referenceInstant))
            read = try await repository.commit(
                prepared.command, expectedBasis: prepared.expectedBasis, at: referenceInstant
            ).read
        }
        if !data.hasPhase(NativeOverviewSampleLedger.historyPhase, in: read) {
            let command = try LedgerCommand(
                identity: .init(
                    operationID: data.phaseID(NativeOverviewSampleLedger.historyPhase),
                    payloadDigest: "native-overview-example-phase-\(NativeOverviewSampleLedger.historyPhase)"),
                operations: data.historySnapshots().map { .capitalSnapshot($0) }, authorDeviceID: deviceID)
            read = try await repository.commit(command, expectedBasis: read.basis, at: referenceInstant).read
        }
        return read
    }
}
