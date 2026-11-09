import Foundation
import VeyrandiApplication
import VeyrandiCore

struct AnalysisWireConversation: Codable {
    struct Turn: Codable { let question: String; let answer: String }
    struct Record: Codable {
        let id: String
        let event: UUID
        let revision: UInt64
        let date: FinancialDate
        let amount: LedgerWireMoney
        let counterparty: String?
        let category: UUID?
        let tags: [UUID]
        let unit: UUID?
    }
    struct Category: Codable { let id: String; let category: UUID; let name: String }
    struct Tag: Codable { let id: String; let tag: UUID; let name: String }
    struct Account: Codable { let id: String; let unit: UUID; let name: String; let currency: String }
    struct Budget: Codable {
        let id: String; let budget: UUID; let name: String; let start: FinancialDate; let end: FinancialDate
        let limit: LedgerWireMoney; let spent: LedgerWireMoney
    }
    struct Charge: Codable { let id: String; let name: String; let date: FinancialDate; let amount: LedgerWireMoney }

    let thread: [Turn]
    let records: [Record]
    let categories: [Category]
    let tags: [Tag]
    let accounts: [Account]
    let budgets: [Budget]
    let subscriptions: [Charge]
    let planned: [Charge]

    init(_ value: NativeConversationContext) {
        budgets = value.budgets.map {
            .init(
                id: $0.id, budget: $0.budget.id.rawValue, name: $0.name, start: $0.period.start, end: $0.period.end,
                limit: .init($0.limit), spent: .init($0.spent))
        }
        subscriptions = value.subscriptions.map {
            .init(id: $0.id, name: $0.name, date: $0.date, amount: .init($0.amount))
        }
        planned = value.planned.map { .init(id: $0.id, name: $0.name, date: $0.date, amount: .init($0.amount)) }
        thread = value.thread.map { .init(question: $0.question, answer: $0.answer) }
        records = value.records.map {
            .init(
                id: $0.id, event: $0.event.id.rawValue, revision: $0.revision.rawValue, date: $0.date,
                amount: .init($0.amount), counterparty: $0.counterparty, category: $0.category?.id.rawValue,
                tags: $0.tags.map(\.id.rawValue).sorted { $0.uuidString < $1.uuidString },
                unit: $0.unit?.id.rawValue)
        }
        categories = value.categories.map { .init(id: $0.id, category: $0.category.id.rawValue, name: $0.name) }
        tags = value.tags.map { .init(id: $0.id, tag: $0.tag.id.rawValue, name: $0.name) }
        accounts = value.accounts.map {
            .init(id: $0.id, unit: $0.unit.id.rawValue, name: $0.name, currency: $0.currency.code)
        }
    }

    func value(spaceID: SpaceID) throws -> NativeConversationContext {
        .init(
            thread: thread.map { .init(question: $0.question, answer: $0.answer) },
            records: try records.map {
                .init(
                    id: $0.id, event: .init(spaceID: spaceID, id: .init($0.event)), revision: .init($0.revision),
                    date: $0.date, amount: try $0.amount.value(), counterparty: $0.counterparty,
                    category: $0.category.map { .init(spaceID: spaceID, id: .init($0)) },
                    tags: Set($0.tags.map { .init(spaceID: spaceID, id: .init($0)) }),
                    unit: $0.unit.map { .init(spaceID: spaceID, id: .init($0)) })
            },
            categories: categories.map {
                .init(id: $0.id, category: .init(spaceID: spaceID, id: .init($0.category)), name: $0.name)
            },
            tags: tags.map { .init(id: $0.id, tag: .init(spaceID: spaceID, id: .init($0.tag)), name: $0.name) },
            accounts: try accounts.map {
                .init(
                    id: $0.id, unit: .init(spaceID: spaceID, id: .init($0.unit)), name: $0.name,
                    currency: try Currency(code: $0.currency))
            },
            budgets: try budgets.map {
                .init(
                    id: $0.id, budget: .init(spaceID: spaceID, id: .init($0.budget)), name: $0.name,
                    period: try .init(start: $0.start, end: $0.end), limit: try $0.limit.value(),
                    spent: try $0.spent.value())
            },
            subscriptions: try subscriptions.map {
                .init(id: $0.id, name: $0.name, date: $0.date, amount: try $0.amount.value())
            },
            planned: try planned.map { .init(id: $0.id, name: $0.name, date: $0.date, amount: try $0.amount.value()) })
    }
}

struct AnalysisWireReply: Codable {
    struct Sentence: Codable { let text: String; let evidence: [String] }
    struct Change: Codable {
        let record: String; let kind: String; let category: String; let tags: [String]; let account: String
    }

    let sentences: [Sentence]
    let changes: [Change]

    init(_ value: NativeConversationReply) {
        sentences = value.sentences.map { .init(text: $0.text, evidence: $0.evidence) }
        changes = value.changes.map {
            .init(record: $0.record, kind: $0.kind, category: $0.category, tags: $0.tags, account: $0.account)
        }
    }

    func value() -> NativeConversationReply {
        .init(
            sentences: sentences.map { .init(text: $0.text, evidence: $0.evidence) },
            changes: changes.map {
                .init(record: $0.record, kind: $0.kind, category: $0.category, tags: $0.tags, account: $0.account)
            })
    }
}
