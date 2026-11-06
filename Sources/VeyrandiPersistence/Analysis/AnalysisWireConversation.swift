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
    }
    struct Category: Codable { let id: String; let category: UUID; let name: String }

    let thread: [Turn]
    let records: [Record]
    let categories: [Category]

    init(_ value: NativeConversationContext) {
        thread = value.thread.map { .init(question: $0.question, answer: $0.answer) }
        records = value.records.map {
            .init(
                id: $0.id, event: $0.event.id.rawValue, revision: $0.revision.rawValue, date: $0.date,
                amount: .init($0.amount), counterparty: $0.counterparty, category: $0.category?.id.rawValue)
        }
        categories = value.categories.map { .init(id: $0.id, category: $0.category.id.rawValue, name: $0.name) }
    }

    func value(spaceID: SpaceID) throws -> NativeConversationContext {
        .init(
            thread: thread.map { .init(question: $0.question, answer: $0.answer) },
            records: try records.map {
                .init(
                    id: $0.id, event: .init(spaceID: spaceID, id: .init($0.event)), revision: .init($0.revision),
                    date: $0.date, amount: try $0.amount.value(), counterparty: $0.counterparty,
                    category: $0.category.map { .init(spaceID: spaceID, id: .init($0)) })
            },
            categories: categories.map {
                .init(id: $0.id, category: .init(spaceID: spaceID, id: .init($0.category)), name: $0.name)
            })
    }
}

struct AnalysisWireReply: Codable {
    struct Sentence: Codable { let text: String; let evidence: [String] }
    struct Change: Codable { let record: String; let category: String }

    let sentences: [Sentence]
    let changes: [Change]

    init(_ value: NativeConversationReply) {
        sentences = value.sentences.map { .init(text: $0.text, evidence: $0.evidence) }
        changes = value.changes.map { .init(record: $0.record, category: $0.category) }
    }

    func value() -> NativeConversationReply {
        .init(
            sentences: sentences.map { .init(text: $0.text, evidence: $0.evidence) },
            changes: changes.map { .init(record: $0.record, category: $0.category) })
    }
}
