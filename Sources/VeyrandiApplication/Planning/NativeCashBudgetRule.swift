public import VeyrandiCore

/// The contribution rule of one envelope. Each amount stays explicit; the contribution is not the target balance.
public struct NativeCashBudgetRule: Hashable, Sendable {
    public enum Kind: String, CaseIterable, Hashable, Sendable { case manual, refill, fixed, recurring, byDate }

    public var kind: Kind = .manual
    public var target: Money?
    public var contribution: Money?
    public var everyCycles = 1
    public var dueDate: FinancialDate?
    public var priority = 0
    public var minimumReserve: Money?
    public var protected = false
    /// Raw field text keeps an unfinished entry through draft recovery. It never reaches the command.
    public var targetText = ""
    public var contributionText = ""
    public var minimumText = ""

    public init() {}

    public init(_ definition: FundingDefinition) throws {
        target = definition.target; priority = definition.priority; minimumReserve = definition.minimumReserve
        protected = definition.purpose == .protectedReserve
        switch definition.policy {
        case .manual: kind = .manual
        case .topUp: kind = .refill
        case .fixed(let money): kind = .fixed; contribution = money
        case .recurringContribution(let money, let every):
            kind = .recurring; contribution = money; everyCycles = every
        case .amountByDate(let day): kind = .byDate; dueDate = day
        case .recurring: throw DomainValidationError.invalidState("unsupported cash budget rule")
        }
    }

    func definition(currency: Currency) throws -> FundingDefinition {
        guard (0...1000).contains(priority), (1...999).contains(everyCycles) else {
            throw DomainValidationError.outOfRange("budget funding rule")
        }
        for amount in [target, contribution, minimumReserve] { try amount?.require(currency: currency) }
        let policy: ContributionPolicy
        switch kind {
        case .manual: policy = .manual
        case .refill:
            guard target != nil else { throw DomainValidationError.missingReference("budget target amount") }
            policy = .topUp
        case .fixed: policy = .fixed(try required(contribution))
        case .recurring:
            policy = .recurringContribution(try required(contribution), everyCycles: everyCycles)
        case .byDate:
            guard target != nil else { throw DomainValidationError.missingReference("budget target amount") }
            guard let dueDate else { throw DomainValidationError.missingReference("budget due date") }
            policy = .amountByDate(dueDate)
        }
        return try .init(
            purpose: protected ? .protectedReserve : .envelope, target: target, policy: policy,
            priority: priority, minimumReserve: minimumReserve)
    }

    private func required(_ value: Money?) throws -> Money {
        guard let value else { throw DomainValidationError.missingReference("budget contribution") }
        return value
    }

    var digestText: String {
        [
            kind.rawValue, target?.amount.canonicalString ?? "", contribution?.amount.canonicalString ?? "",
            String(everyCycles), dueDate.map { "\($0.year)-\($0.month)-\($0.day)" } ?? "", String(priority),
            minimumReserve?.amount.canonicalString ?? "", String(protected),
        ].joined(separator: "|")
    }
}
