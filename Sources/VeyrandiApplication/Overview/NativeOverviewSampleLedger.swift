import Foundation
import VeyrandiCore

struct NativeOverviewSampleLedger {
    let dataset: NativeOverviewSampleDataset
    let metadata: RecordMetadata
    let savings: Account
    let everyday: Account
    let savingsUnit: AccountUnit
    let everydayUnit: AccountUnit

    init(dataset: NativeOverviewSampleDataset) throws {
        self.dataset = dataset
        let metadata = try RecordMetadata(spaceID: dataset.scope.spaceID, createdAt: dataset.referenceInstant)
        self.metadata = metadata
        let savings = try Account(
            id: .init(Self.id(1)), metadata: metadata, name: dataset.name("Savings"), type: .savings)
        let everyday = try Account(
            id: .init(Self.id(2)), metadata: metadata, name: dataset.name("Everyday"), type: .bank)
        self.savings = savings; self.everyday = everyday
        savingsUnit = try .init(
            id: .init(Self.id(3)), metadata: metadata,
            account: .init(spaceID: dataset.scope.spaceID, id: savings.id), currency: .eur)
        everydayUnit = try .init(
            id: .init(Self.id(4)), metadata: metadata,
            account: .init(spaceID: dataset.scope.spaceID, id: everyday.id), currency: .eur)
    }

    static func id(_ number: Int) -> UUID {
        UUID(
            uuid: (
                0x76, 0x65, 0x79, 0x72, 0x61, 0x6e, 0x44, 0x69, 0x80, 0x76, 0, 0, 0, 0,
                UInt8((number >> 8) & 255), UInt8(number & 255)
            ))
    }
    func id(_ number: Int) -> UUID { Self.id(number) }
    func phaseID(_ phase: Int) -> UUID { id(900 + phase) }
    func hasPhase(_ phase: Int, in read: FinancialEngineRead) -> Bool {
        read.ledger.receipt(for: phaseID(phase)) != nil
    }
    func command(operations: [LedgerCommandOperation], phase: Int) throws -> LedgerCommand {
        try .init(
            identity: .init(operationID: phaseID(phase), payloadDigest: "native-overview-example-phase-\(phase)"),
            operations: operations, authorDeviceID: dataset.deviceID, detailedHistory: true)
    }
    func date(_ month: Int, _ day: Int) throws -> FinancialDate {
        let reference = dataset.referenceDate
        let months = reference.year * 12 + reference.month - 1 + month - 9
        let first = try FinancialDate(year: months / 12, month: months % 12 + 1, day: 1)
        return try .init(year: first.year, month: first.month, day: min(day, first.daysInMonth))
    }
    func monthEnd(_ month: Int) throws -> FinancialDate { try date(month, 31) }
    func recordedAt(month: Int) throws -> Date {
        let days = max(0, try monthEnd(month).days(to: dataset.referenceDate))
        return dataset.referenceInstant.addingTimeInterval(Double(-days) * 86400)
    }
    func goalSource() throws -> NativeGoalSource {
        let target = try FundingTarget(
            id: .init(id(70)), metadata: metadata, name: dataset.name("Emergency fund"),
            definition: .init(purpose: .goal, target: Money("5000", currency: .eur), policy: .manual))
        let goal = try SavingsGoal(
            id: .init(id(71)), metadata: metadata, target: .init(spaceID: dataset.scope.spaceID, id: target.id))
        return try .init(goal: goal, target: target)
    }
    func baseOperations() throws -> [LedgerCommandOperation] {
        var operations: [LedgerCommandOperation] = [
            .account(savings), .account(everyday), .unit(savingsUnit), .unit(everydayUnit),
        ]
        operations.append(
            .opening(
                try .init(
                    id: .init(id(5)), metadata: metadata, unit: savingsUnit, amount: Money("8700", currency: .eur),
                    date: date(4, 1))))
        operations.append(
            .opening(
                try .init(
                    id: .init(id(6)), metadata: metadata, unit: everydayUnit, amount: Money("738", currency: .eur),
                    date: date(4, 1))))
        operations += try transactionOperations()
        let source = try goalSource()
        operations += [.fundingTarget(source.target), .goal(source.goal)]
        operations += try capitalOperations()
        return operations
    }
    func content() throws -> NativeOverviewState {
        let trip = try NativeOverviewTrip(
            id: id(85),
            definition: .init(
                name: dataset.name("Tbilisi trip"), dates: .init(start: date(10, 3), end: date(10, 9)),
                budget: Money("900", currency: .eur)), linkedEventIDs: [id(100 + 18 * 4), id(100 + 19 * 4)])
        let work = try NativeOverviewWorkInsight(
            cost: .price(name: dataset.name("Laptop plan"), amount: Money("1600", currency: .eur)),
            earnings: .entered(netPay: Money("3200", currency: .eur), paidHours: ExactDecimal("160")),
            period: .init(start: date(9, 1), end: monthEnd(9)))
        return try .init(scope: dataset.scope, trips: [trip], workInsight: work)
    }
}
