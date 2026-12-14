#if DEBUG
    import Foundation

    enum PrototypeDestination: String, CaseIterable, Identifiable {
        case overview
        case transactions
        case planning
        case capital
        case analytics

        var id: Self { self }

        var title: String {
            switch self {
            case .overview: "Overview"
            case .transactions: "Transactions"
            case .planning: "Planning"
            case .capital: "Capital"
            case .analytics: "Analytics"
            }
        }

        var symbol: String {
            switch self {
            case .overview: "square.grid.2x2"
            case .transactions: "list.bullet.rectangle"
            case .planning: "calendar.badge.clock"
            case .capital: "building.columns"
            case .analytics: "chart.bar.xaxis"
            }
        }
    }

    struct PrototypeAccount: Identifiable, Hashable {
        let id: String
        var name: String
        var currency: String
        var balance: Decimal
    }

    struct PrototypeRecord: Identifiable, Hashable {
        enum Kind: String, CaseIterable, Identifiable {
            case expense
            case income
            case transfer
            case refund

            var id: Self { self }

            var title: String {
                switch self {
                case .expense: "Expense"
                case .income: "Income"
                case .transfer: "Transfer"
                case .refund: "Refund"
                }
            }
        }

        let id: UUID
        var kind: Kind
        var day: Date
        var payee: String
        var category: String
        var account: String
        var amount: Decimal
        var currency: String
        var note: String
    }

    struct PrototypeBook {
        var space: String
        var spaces: [String]
        var accounts: [PrototypeAccount]
        var categories: [String]
        var records: [PrototypeRecord]
        var reviewCount: Int

        static let today = Date(timeIntervalSince1970: 1_797_206_400)

        static let sample = PrototypeBook(
            space: "Personal",
            spaces: ["Personal", "Family", "Trip to Lisbon"],
            accounts: accounts,
            categories: [
                "Food", "Groceries", "Transport", "Subscriptions", "Health", "Books", "Utilities", "Salary",
            ],
            records: records,
            reviewCount: 3
        )

        private static let accounts = [
            PrototypeAccount(id: "card", name: "Everyday card", currency: "EUR", balance: 2418.37),
            PrototypeAccount(id: "cash", name: "Cash", currency: "EUR", balance: 86.50),
            PrototypeAccount(
                id: "rub", name: "Ruble savings account with a long name", currency: "RUB", balance: 184_250
            ),
        ]

        private static let payees: [(payee: String, category: String, amount: Decimal)] = [
            ("Corner bakery", "Food", 4.80),
            ("Supermarket", "Groceries", 63.12),
            ("City transport", "Transport", 2.90),
            ("Streaming service", "Subscriptions", 12.99),
            ("Pharmacy", "Health", 18.45),
            ("Bookshop on the long avenue near the river station", "Books", 27.00),
            ("Restaurant", "Food", 54.20),
            ("Electricity company", "Utilities", 71.08),
        ]

        private static var records: [PrototypeRecord] {
            var records = (0 ..< 60).map { index in
                let entry = payees[index % payees.count]
                return PrototypeRecord(
                    id: UUID(), kind: .expense, day: today.addingTimeInterval(-86400 * Double(index / 2)),
                    payee: entry.payee, category: entry.category, account: accounts[index % 2].name,
                    amount: -entry.amount - Decimal(index % 5), currency: "EUR", note: ""
                )
            }
            records[3].kind = .income
            records[3].payee = "Employer"
            records[3].category = "Salary"
            records[3].amount = 3250
            records[9].kind = .transfer
            records[9].payee = "To Ruble savings account with a long name"
            records[9].category = ""
            records[9].amount = -15000
            records[9].currency = "RUB"
            records[9].account = accounts[2].name
            records[14].kind = .refund
            records[14].amount = 8.40
            return records
        }
    }
#endif
