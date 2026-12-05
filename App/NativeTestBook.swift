#if DEBUG
    import Foundation

    struct NativeTestBook: Codable, Hashable, Sendable {
        struct Account: Codable, Hashable, Sendable {
            var name: String
            var currency: String
            var opening: String
            var type: String
            var openedDaysAgo: Int
        }

        struct Record: Codable, Hashable, Sendable {
            var kind: String
            var account: String
            var amount: String
            var category: String?
            var note: String
            var daysAgo: Int
            var currency: String?
            var rate: String?
            var history: History?
        }

        struct History: Codable, Hashable, Sendable {
            var source: String
            var label: String
            var quote: String?
            var inferred: [String]
        }

        struct Goal: Codable, Hashable, Sendable {
            var name: String
            var currency: String
            var target: String
        }

        struct Debt: Codable, Hashable, Sendable {
            var name: String
            var direction: String
            var currency: String
            var principal: String
        }

        struct Holding: Codable, Hashable, Sendable {
            var name: String
            var unit: String
            var currency: String
            var quantity: String
            var ownership: String
            var cost: String?
            var account: String?
            var daysAgo: Int
        }

        struct CashBudget: Codable, Hashable, Sendable {
            var name: String
            var currency: String
            var category: String
        }

        static let argument = "-native-test-book"

        var currency: String
        var accounts: [Account] = []
        var categories: [String] = []
        var tags: [String] = []
        var records: [Record] = []
        var goals: [Goal] = []
        var debts: [Debt] = []
        var holdings: [Holding] = []
        var cashBudgets: [CashBudget] = []

        init(currency: String = "EUR") {
            self.currency = currency
        }

        var launchArguments: [String] {
            do {
                let data: Data = try JSONEncoder().encode(self)
                guard let text = String(bytes: data, encoding: .utf8) else {
                    preconditionFailure("fixture: not UTF-8")
                }
                return [Self.argument, text]
            } catch {
                preconditionFailure("fixture: \(error)")
            }
        }

        func account(
            _ name: String, currency: String? = nil, opening: String = "0", type: String = "bank",
            openedDaysAgo: Int = 0
        ) -> Self {
            var book = self
            book.accounts.append(
                .init(
                    name: name, currency: currency ?? self.currency, opening: opening, type: type,
                    openedDaysAgo: openedDaysAgo))
            return book
        }

        func category(_ name: String) -> Self {
            var book = self
            book.categories.append(name)
            return book
        }

        func tag(_ name: String) -> Self {
            var book = self
            book.tags.append(name)
            return book
        }

        func expense(
            _ amount: String, account: String? = nil, category: String? = nil, note: String = "", daysAgo: Int = 0
        ) -> Self {
            record(
                .init(
                    kind: "expense", account: account ?? accounts.first?.name ?? "", amount: amount,
                    category: category, note: note, daysAgo: daysAgo, currency: nil, rate: nil))
        }

        func expense(_ amount: String, account: String? = nil, currency: String, rate: String) -> Self {
            record(
                .init(
                    kind: "expense", account: account ?? accounts.first?.name ?? "", amount: amount, category: nil,
                    note: "", daysAgo: 0, currency: currency, rate: rate))
        }

        func income(
            _ amount: String, account: String? = nil, category: String? = nil, note: String = "", daysAgo: Int = 0
        ) -> Self {
            record(
                .init(
                    kind: "income", account: account ?? accounts.first?.name ?? "", amount: amount,
                    category: category, note: note, daysAgo: daysAgo, currency: nil, rate: nil))
        }

        func history(_ amount: String, category: String? = nil, daysAgo: Int = 0, source: History) -> Self {
            record(
                .init(
                    kind: "expense", account: accounts.first?.name ?? "", amount: amount, category: category,
                    note: "", daysAgo: daysAgo, currency: nil, rate: nil, history: source))
        }

        func goal(_ name: String, target: String, currency: String? = nil) -> Self {
            var book = self
            book.goals.append(.init(name: name, currency: currency ?? self.currency, target: target))
            return book
        }

        func debt(_ name: String, principal: String, direction: String = "owed", currency: String? = nil) -> Self {
            var book = self
            book.debts.append(
                .init(name: name, direction: direction, currency: currency ?? self.currency, principal: principal))
            return book
        }

        func cashBudget(_ name: String, category: String, currency: String? = nil) -> Self {
            var book = self
            book.cashBudgets.append(.init(name: name, currency: currency ?? self.currency, category: category))
            return book
        }

        func holding(_ name: String, quantity: String = "10", ownership: String = "50") -> Self {
            holding(
                .init(
                    name: name, unit: "shares", currency: currency, quantity: quantity, ownership: ownership,
                    cost: "100", account: nil, daysAgo: 0))
        }

        func holding(_ holding: Holding) -> Self {
            var book = self
            book.holdings.append(holding)
            return book
        }

        private func record(_ record: Record) -> Self {
            var book = self
            book.records.append(record)
            return book
        }
    }
#endif
