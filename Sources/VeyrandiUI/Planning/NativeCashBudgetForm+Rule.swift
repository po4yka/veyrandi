#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    extension NativeCashBudgetForm {
        static func text(_ value: Money, _ locale: Locale) -> String {
            LocalizedMoneyInput.text(value, locale: locale)
        }
        var ruleTextIsReadable: Bool {
            guard let currency = input.currency else { return true }
            var texts = [input.rule.targetText, input.rule.minimumText]
            if input.rule.kind == .fixed || input.rule.kind == .recurring { texts.append(input.rule.contributionText) }
            return texts.allSatisfy {
                $0.isEmpty || (LocalizedMoneyInput.amount($0, currency: currency, locale: inputLocale)) != nil
            }
        }
        func parsedRule(_ raw: NativeCashBudgetRule) -> NativeCashBudgetRule {
            var rule = raw
            func money(_ text: String) -> Money? {
                guard let currency = input.currency else { return nil }
                return LocalizedMoneyInput.amount(text, currency: currency, locale: inputLocale)
            }
            rule.target = money(rule.targetText)
            rule.minimumReserve = money(rule.minimumText)
            rule.contribution = rule.kind == .fixed || rule.kind == .recurring ? money(rule.contributionText) : nil
            rule.dueDate = rule.kind == .byDate ? day(dueDate) : nil
            return rule
        }
    }

#endif
