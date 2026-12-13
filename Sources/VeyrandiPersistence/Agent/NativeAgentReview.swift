public import Foundation
public import VeyrandiCore

public struct NativeAgentReviewRecord: Hashable, Sendable {
    public struct Amount: Hashable, Sendable {
        public let account: String?
        public let money: Money
    }

    public let note: String?
    public let date: FinancialDate
    public let amounts: [Amount]
    public let categories: [String]
    public let tags: [String]
    public let counterparties: [String]
    public let excluded: Bool
    public let active: Bool
}

public struct NativeAgentReviewField: Hashable, Sendable {
    public let path: String
    public let before: String?
    public let after: String?
}

public struct NativeAgentReviewChange: Identifiable, Hashable, Sendable {
    public enum Subject: Hashable, Sendable {
        case record(
            before: NativeAgentReviewRecord?, after: NativeAgentReviewRecord?, fields: [NativeAgentReviewField])
        case entity(kind: String, name: String?, fields: [NativeAgentReviewField])
    }

    public let id: LedgerEntityReference
    public let subject: Subject
}

public struct NativeAgentReview: Hashable, Sendable {
    public let changes: [NativeAgentReviewChange]
    public let outdated: Bool
}

extension NativeAgentProposalReview {
    public static func review(_ proposal: NativeAgentProposal, in book: LedgerBook, at instant: Date)
        -> NativeAgentReview
    {
        do {
            let application = try preview(proposal, in: book, at: instant)
            guard !application.replayed, case .committed(let targets) = application.result.outcome else {
                return NativeAgentReview(changes: [], outdated: true)
            }
            let changes = try changes(targets, from: book, to: application.book)
            return NativeAgentReview(changes: changes, outdated: false)
        } catch {
            return NativeAgentReview(changes: [], outdated: true)
        }
    }

    private static func changes(_ targets: [LedgerEntityReference], from before: LedgerBook, to after: LedgerBook)
        throws -> [NativeAgentReviewChange]
    {
        let references = targets.map(LedgerWireEntityReference.init)
        let selected = Dictionary(grouping: references, by: \.kind).mapValues { Set($0.map(\.reference.id)) }
        let old = try NativeAgentReviewValues(book: before, selected: selected)
        let new = try NativeAgentReviewValues(book: after, selected: selected)
        return try zip(targets, references).map { target, wire in
            let prior = old[wire]
            let next = new[wire]
            guard let value = next ?? prior, let section = NativeAgentSection.section(for: wire.kind)?.name else {
                throw DomainValidationError.missingReference("proposal review value")
            }
            var changes = fields(from: prior?.value, to: next?.value)
            if wire.kind == .event {
                return .init(id: target, subject: .record(before: prior?.record, after: next?.record, fields: changes))
            }
            if wire.kind == .account || wire.kind == .category, let prior, let next, prior.position != next.position {
                changes.append(.init(path: "position", before: String(prior.position), after: String(next.position)))
            }
            let name = (wire.kind == .debt ? value.value["debt"] : value.value)?["name"]?.text
            return .init(id: target, subject: .entity(kind: section, name: name, fields: changes))
        }
    }

    private static func fields(from before: NativeAgentJSON?, to after: NativeAgentJSON?) -> [NativeAgentReviewField] {
        var old: [String: String] = [:]
        var new: [String: String] = [:]
        before.map { flatten($0, "", into: &old) }
        after.map { flatten($0, "", into: &new) }
        return Set(old.keys).union(new.keys).sorted().compactMap { path in
            old[path] == new[path] ? nil : NativeAgentReviewField(path: path, before: old[path], after: new[path])
        }
    }

    private static func flatten(_ value: NativeAgentJSON, _ path: String, into result: inout [String: String]) {
        switch value {
        case .object(let fields): flatten(fields, path, into: &result)
        case .array(let items):
            for (index, child) in items.enumerated() { flatten(child, path + ".\(index + 1)", into: &result) }
        case .string(let text): result[path] = text
        case .integer(let number): result[path] = String(number)
        case .number(let number): result[path] = String(number)
        case .bool(let flag): result[path] = String(flag)
        case .null: break
        }
    }

    private static func flatten(
        _ fields: [String: NativeAgentJSON], _ path: String, into result: inout [String: String]
    ) {
        if fields.count == 1, let only = fields.first, case .object(let inner) = only.value, inner.isEmpty {
            result[path] = only.key
            return
        }
        for (key, child) in fields where !(key == "id" && path.isEmpty) {
            if key == "metadata" {
                child["state"].map { flatten($0, path.isEmpty ? "state" : path + ".state", into: &result) }
            } else {
                flatten(child, key == "_0" ? path : path.isEmpty ? key : path + "." + key, into: &result)
            }
        }
    }
}
