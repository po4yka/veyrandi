#if os(iOS)
    import Foundation
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    enum NativeRuleMark: Hashable {
        case letters(String)
        case symbol(String)

        static func payee(_ name: String, locale: Locale) -> Self {
            let words = name.split { !$0.isLetter && !$0.isNumber }
            guard let first = words.first else { return .symbol("storefront") }
            let second =
                words.count > 1 ? words[1].prefix(1).uppercased(with: locale) : String(first.dropFirst().prefix(1))
            return .letters(first.prefix(1).uppercased(with: locale) + second)
        }
    }

    struct NativeRuleSummary: Equatable {
        struct Condition: Hashable {
            let mark: NativeRuleMark
            let kind: String?
            let value: String
        }

        struct Outcome: Hashable {
            let identity: NativeEntityIdentity
            let symbol: String?
            let kind: String?
            let value: String
        }

        static let shownMarks = 3

        let conditions: [Condition]
        let outcomes: [Outcome]
        let marks: [NativeRuleMark]
        let active: Bool

        init(_ rule: ClassificationRule, in book: LedgerBook, hidden: Bool, locale: Locale) {
            let text = Localizer(locale: locale)
            active = rule.metadata.state.isActive
            guard !hidden else {
                conditions = [.init(mark: .symbol("doc.text"), kind: nil, value: text("Rule"))]
                outcomes = [.init(identity: .uncategorized, symbol: "tag", kind: nil, value: "")]
                marks = conditions.map(\.mark)
                return
            }
            conditions =
                rule.conditions.isEmpty
                ? [.init(mark: .symbol("doc.text"), kind: nil, value: text("New record"))]
                : rule.conditions.map { Self.condition($0, in: book, text: text) }
            outcomes = Self.outcomes(rule.action, in: book, text: text)
            marks = Self.shown(conditions.map(\.mark), locale: locale)
        }

        private static func shown(_ all: [NativeRuleMark], locale: Locale) -> [NativeRuleMark] {
            guard all.count > shownMarks else { return all }
            let more = all.count - shownMarks + 1
            return all.prefix(shownMarks - 1) + [
                .letters(more.formatted(.number.sign(strategy: .always()).locale(locale)))
            ]
        }

        func matches(_ term: String) -> Bool {
            (conditions.map(\.value) + outcomes.map(\.value)).contains { $0.containsInSearch(term) }
        }

        func spoken(_ text: Localizer) -> String {
            let when = conditions.map { [$0.kind, $0.value].compactMap(\.self).joined(separator: " ") }
            let then = outcomes.filter { !$0.value.isEmpty }
                .map { [$0.kind, $0.value].compactMap(\.self).joined(separator: " ") }
            let state = active ? [] : [text("Archived")]
            return (when + (then.isEmpty ? [] : [text("Then set")] + then) + state).joined(separator: ", ")
        }

        static func categories(of payee: Counterparty, in book: LedgerBook) -> [VeyrandiCore.Category] {
            let leading = book.catalog.rules
                .filter { rule in
                    rule.metadata.state.isActive
                        && rule.conditions.contains { condition in
                            switch condition {
                            case .counterparty(let reference): reference.id == payee.id
                            case .textContains(let term): payee.name.containsInSearch(term)
                            default: false
                            }
                        }
                }
                .sorted { $0.rank < $1.rank }
            var seen: Set<EntityID<VeyrandiCore.Category>> = []
            return leading.compactMap(\.action.category).filter { seen.insert($0.id).inserted }
                .compactMap { reference in book.catalog.categories.first { $0.id == reference.id } }
        }

        private static func condition(
            _ condition: RuleCondition, in book: LedgerBook, text: Localizer
        ) -> Condition {
            switch condition {
            case .counterparty(let reference):
                let name = book.catalog.counterparties.first { $0.id == reference.id }?.name
                return .init(
                    mark: .payee(name ?? "", locale: text.locale), kind: text("Payee"),
                    value: name ?? text("Unavailable"))
            case .account(let reference):
                let name = book.accounts.first { $0.id == reference.id }?.name
                return .init(
                    mark: .symbol("wallet.bifold"), kind: text("Account"), value: name ?? text("Unavailable"))
            case .currency(let currency):
                return .init(mark: .letters(currency.code), kind: text("Currency"), value: currency.code)
            case .purpose(let purpose):
                let symbol =
                    switch purpose {
                    case .income: "arrow.down.left"
                    case .transferPrincipal: "arrow.left.arrow.right"
                    default: "arrow.up.right"
                    }
                return .init(
                    mark: .symbol(symbol), kind: text("Record type"),
                    value: text(String.LocalizationValue(purpose.nativeTitle)))
            case .textContains(let term):
                let open = text.locale.quotationBeginDelimiter ?? "“", close = text.locale.quotationEndDelimiter ?? "”"
                return .init(
                    mark: .symbol("text.magnifyingglass"), kind: text("Payee name contains"),
                    value: open + term + close)
            }
        }

        private static func outcomes(_ action: RuleAction, in book: LedgerBook, text: Localizer) -> [Outcome] {
            var result: [Outcome] = []
            if let reference = action.category {
                let category = book.catalog.categories.first { $0.id == reference.id }
                result.append(
                    .init(
                        identity: category.map { .of($0) } ?? .uncategorized, symbol: nil, kind: text("Category"),
                        value: category?.name ?? text("Unavailable")))
            }
            let tags = action.tags.map { reference in
                book.catalog.tags.first { $0.id == reference.id }?.name ?? text("Unavailable")
            }
            for name in tags.sorted(using: String.StandardComparator.localizedStandard) {
                result.append(.init(identity: .uncategorized, symbol: "tag", kind: text("Tag"), value: name))
            }
            if let reference = action.accountUnit {
                let name = NativeAccountUnitLabel.textIfInBook(
                    for: reference, in: book, hidden: false, locale: text.locale)
                result.append(
                    .init(
                        identity: .uncategorized, symbol: "wallet.bifold", kind: text("Account"),
                        value: name ?? text("Unavailable")))
            }
            if action.excludedFromReports {
                result.append(
                    .init(
                        identity: .uncategorized, symbol: "eye.slash", kind: nil,
                        value: text("Excluded from reports")))
            }
            return result
        }
    }
#endif
