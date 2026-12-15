public import Foundation
public import SwiftUI
public import VeyrandiCore

public struct NativeRuleConditionInput: Identifiable {
    public enum Kind: String, CaseIterable {
        case payee, payeeContains, account, currency, purpose
        public var title: LocalizedStringKey {
            switch self {
            case .payee: "Payee"
            case .payeeContains: "Payee name contains"
            case .account: "Account"
            case .currency: "Currency"
            case .purpose: "Record type"
            }
        }
    }
    public let id = UUID()
    public var kind: Kind = .payee
    public var payee: ScopedReference<Counterparty>?
    public var account: ScopedReference<Account>?
    public var text = ""
    public var currency = "EUR"
    public var purpose = ComponentPurpose.expense
    public init() {}
    public init(_ condition: RuleCondition) {
        switch condition {
        case .counterparty(let value): kind = .payee; payee = value
        case .textContains(let value): kind = .payeeContains; text = value
        case .account(let value): kind = .account; account = value
        case .currency(let value): kind = .currency; currency = value.code
        case .purpose(let value): kind = .purpose; purpose = value
        }
    }
    public func condition() throws -> RuleCondition {
        switch kind {
        case .payee:
            guard let payee else { throw DomainValidationError.missingReference("rule payee") }
            return .counterparty(payee)
        case .account:
            guard let account else { throw DomainValidationError.missingReference("rule account") }
            return .account(account)
        case .currency:
            return .currency(
                try Currency(code: currency.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()))
        case .purpose: return .purpose(purpose)
        case .payeeContains: return .textContains(text.trimmingCharacters(in: .whitespacesAndNewlines))
        }
    }
}
