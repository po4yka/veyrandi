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

        static let argument = "-native-test-book"

        var currency: String
        var accounts: [Account] = []
        var categories: [String] = []
        var records: [Record] = []
        var goals: [Goal] = []
        var debts: [Debt] = []

        init(currency: String = "EUR") {
            self.currency = currency
        }

        var launchArguments: [String] {
            let json = (try? JSONEncoder().encode(self)).flatMap { String(bytes: $0, encoding: .utf8) }
            return [Self.argument, json ?? ""]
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

        func expense(
            _ amount: String, account: String? = nil, category: String? = nil, note: String = "", daysAgo: Int = 0
        ) -> Self {
            record(
                .init(
                    kind: "expense", account: account ?? accounts.first?.name ?? "", amount: amount,
                    category: category, note: note, daysAgo: daysAgo))
        }

        func income(
            _ amount: String, account: String? = nil, category: String? = nil, note: String = "", daysAgo: Int = 0
        ) -> Self {
            record(
                .init(
                    kind: "income", account: account ?? accounts.first?.name ?? "", amount: amount,
                    category: category, note: note, daysAgo: daysAgo))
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

        private func record(_ record: Record) -> Self {
            var book = self
            book.records.append(record)
            return book
        }
    }
#endif
