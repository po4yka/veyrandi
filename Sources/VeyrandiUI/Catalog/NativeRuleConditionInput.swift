#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiCore

    struct NativeRuleConditionInput: Identifiable {
        enum Kind: String, CaseIterable {
            case payee, payeeContains, account, currency, purpose
            var title: LocalizedStringKey {
                switch self {
                case .payee: "Payee"
                case .payeeContains: "Payee name contains"
                case .account: "Account"
                case .currency: "Currency"
                case .purpose: "Record type"
                }
            }
        }
        let id = UUID()
        var kind: Kind = .payee
        var payee: ScopedReference<Counterparty>?
        var account: ScopedReference<Account>?
        var text = ""
        var currency = "EUR"
        var purpose = ComponentPurpose.expense
        init() {}
        init(_ condition: RuleCondition) {
            switch condition {
            case .counterparty(let value): kind = .payee; payee = value
            case .textContains(let value): kind = .payeeContains; text = value
            case .account(let value): kind = .account; account = value
            case .currency(let value): kind = .currency; currency = value.code
            case .purpose(let value): kind = .purpose; purpose = value
            }
        }
        func condition() throws -> RuleCondition {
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
#endif
