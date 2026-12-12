public import VeyrandiCore

public struct NativeConversationRequest: Hashable, Sendable {
    public static let longestQuestion = 2_000
    public let question: String
    public init(question: String) { self.question = question }
}

public enum NativeConversationValueKind: String, Hashable, Sendable {
    case balance, spendingCurrent, spendingPrevious, spendingChange, totalCurrent, totalPrevious
    case workCost, totalChange
    case budgetLimit, budgetSpent, subscriptionCharge, subscriptionYear, subscriptionMonth, plannedPayment
}

public struct NativeConversationValue: Hashable, Sendable, Identifiable {
    public let id: String
    public let kind: NativeConversationValueKind
    public let name: String
    public let money: Money
    public let records: [ScopedReference<LedgerEvent>]
    public var item: String?
    public var work: NativeWorkAnalysis?
    public var estimated = false
}

public struct NativeConversationRecord: Hashable, Sendable, Identifiable {
    public let id: String
    public let event: ScopedReference<LedgerEvent>
    public let revision: Revision
    public let date: FinancialDate
    public let amount: Money
    public let counterparty: String?
    public let category: ScopedReference<VeyrandiCore.Category>?
    public let tags: Set<ScopedReference<Tag>>
    public let unit: ScopedReference<AccountUnit>?
    public init(
        id: String, event: ScopedReference<LedgerEvent>, revision: Revision, date: FinancialDate, amount: Money,
        counterparty: String?, category: ScopedReference<VeyrandiCore.Category>?,
        tags: Set<ScopedReference<Tag>> = [], unit: ScopedReference<AccountUnit>? = nil
    ) {
        self.id = id; self.event = event; self.revision = revision; self.date = date; self.amount = amount
        self.counterparty = counterparty; self.category = category; self.tags = tags; self.unit = unit
    }
}

public struct NativeConversationTag: Hashable, Sendable, Identifiable {
    public let id: String
    public let tag: ScopedReference<Tag>
    public let name: String
    public init(id: String, tag: ScopedReference<Tag>, name: String) { self.id = id; self.tag = tag; self.name = name }
}

public struct NativeConversationAccount: Hashable, Sendable, Identifiable {
    public let id: String
    public let unit: ScopedReference<AccountUnit>
    public let name: String
    public let currency: Currency
    public init(id: String, unit: ScopedReference<AccountUnit>, name: String, currency: Currency) {
        self.id = id; self.unit = unit; self.name = name; self.currency = currency
    }
}

public struct NativeConversationCategory: Hashable, Sendable, Identifiable {
    public let id: String
    public let category: ScopedReference<VeyrandiCore.Category>
    public let name: String
    public init(id: String, category: ScopedReference<VeyrandiCore.Category>, name: String) {
        self.id = id; self.category = category; self.name = name
    }
}

public struct NativeConversationTurn: Hashable, Sendable {
    public let question: String
    public let answer: String
    public init(question: String, answer: String) { self.question = question; self.answer = answer }
}

public struct NativeConversationContext: Hashable, Sendable {
    public static let recordLimit = 40
    public static let categoryLimit = 100
    public static let tagLimit = 30
    public static let threadLimit = 6
    public static let smallModel = 8_192
    public let thread: [NativeConversationTurn]
    public let records: [NativeConversationRecord]
    public let categories: [NativeConversationCategory]
    public let tags: [NativeConversationTag]
    public let accounts: [NativeConversationAccount]
    public let budgets: [NativeConversationBudget]
    public let subscriptions: [NativeConversationCharge]
    public let planned: [NativeConversationCharge]
    public init(
        thread: [NativeConversationTurn], records: [NativeConversationRecord],
        categories: [NativeConversationCategory], tags: [NativeConversationTag] = [],
        accounts: [NativeConversationAccount] = [], budgets: [NativeConversationBudget] = [],
        subscriptions: [NativeConversationCharge] = [], planned: [NativeConversationCharge] = []
    ) {
        self.thread = thread; self.records = records; self.categories = categories; self.tags = tags
        self.accounts = accounts; self.budgets = budgets; self.subscriptions = subscriptions; self.planned = planned
    }

    func with(thread: [NativeConversationTurn]) -> Self {
        .init(
            thread: thread, records: records, categories: categories, tags: tags, accounts: accounts,
            budgets: budgets, subscriptions: subscriptions, planned: planned)
    }
}

public struct NativeConversationReply: Hashable, Sendable {
    public struct Sentence: Hashable, Sendable {
        public let text: String
        public let evidence: [String]
        public init(text: String, evidence: [String]) { self.text = text; self.evidence = evidence }
    }
    public struct Change: Hashable, Sendable {
        public let record: String
        public let kind: String
        public let category: String
        public let tags: [String]
        public let account: String
        public init(record: String, kind: String, category: String, tags: [String], account: String) {
            self.record = record; self.kind = kind; self.category = category; self.tags = tags; self.account = account
        }
        public init(record: String, category: String) {
            self.init(record: record, kind: "category", category: category, tags: [], account: "")
        }
        public init(record: String, tags: [String]) {
            self.init(record: record, kind: "tags", category: "", tags: tags, account: "")
        }
        public init(record: String, account: String) {
            self.init(record: record, kind: "account", category: "", tags: [], account: account)
        }
    }
    public let sentences: [Sentence]
    public let changes: [Change]
    public init(sentences: [Sentence], changes: [Change] = []) { self.sentences = sentences; self.changes = changes }
}

public struct NativeConversationSentence: Hashable, Sendable {
    public enum Part: Hashable, Sendable {
        case text(String)
        case amount(Money, estimated: Bool)
        case workHours(NativeWorkAnalysis)
    }
    public enum Evidence: Hashable, Sendable {
        case value(NativeConversationValue)
        case record(NativeConversationRecord)
    }
    public let parts: [Part]
    public let evidence: [Evidence]
}

public struct NativeConversationChange: Hashable, Sendable, Identifiable {
    public enum Edit: Hashable, Sendable {
        case category(before: ScopedReference<VeyrandiCore.Category>?, after: ScopedReference<VeyrandiCore.Category>?)
        case addTags([NativeConversationTag])
        case account(source: NativeConversationAccount, target: NativeConversationAccount)
    }
    public let id: String
    public let record: ScopedReference<LedgerEvent>
    public let expectedRevision: Revision
    public let edit: Edit

    public var before: ScopedReference<VeyrandiCore.Category>? {
        if case .category(let before, _) = edit { before } else { nil }
    }
    public var after: ScopedReference<VeyrandiCore.Category>? {
        if case .category(_, let after) = edit { after } else { nil }
    }
}

public struct NativeConversationAnswer: Hashable, Sendable {
    public let sentences: [NativeConversationSentence]
    public let changes: [NativeConversationChange]
}
