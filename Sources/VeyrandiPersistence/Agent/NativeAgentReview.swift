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

    public let id: UUID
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
            return NativeAgentReview(changes: try changes(targets, from: book, to: application.book), outdated: false)
        } catch {
            return NativeAgentReview(changes: [], outdated: true)
        }
    }

    private static func changes(_ targets: [LedgerEntityReference], from before: LedgerBook, to after: LedgerBook)
        throws -> [NativeAgentReviewChange]
    {
        let rows = (before: NativeAgentRecordRows(before), after: NativeAgentRecordRows(after))
        let canonical = (
            before: try NativeAgentReadTools.canonical(before), after: try NativeAgentReadTools.canonical(after)
        )
        func states(_ id: UUID, _ section: String) -> (before: NativeAgentJSON?, after: NativeAgentJSON?) {
            let value = NativeAgentValue.id(id)
            return (
                entity(value, in: canonical.before[section], nested: section == "debts"),
                entity(value, in: canonical.after[section], nested: section == "debts")
            )
        }
        var seen: Set<UUID> = []
        var result: [NativeAgentReviewChange] = []
        for target in targets {
            if case .event(let reference) = target {
                guard seen.insert(reference.id.rawValue).inserted else { continue }
                let old = before.events.first { $0.id == reference.id }.map(rows.before.review)
                let new = after.events.first { $0.id == reference.id }.map(rows.after.review)
                let stored = states(reference.id.rawValue, "events")
                let changed = old == nil || new == nil ? [] : fields(from: stored.before, to: stored.after)
                result.append(
                    .init(id: reference.id.rawValue, subject: .record(before: old, after: new, fields: changed)))
                continue
            }
            let wire = LedgerWireEntityReference(target)
            guard ![.component, .classification, .movement].contains(wire.kind), seen.insert(wire.reference.id).inserted
            else { continue }
            guard let section = NativeAgentWritePreview.sections[wire.kind] else {
                result.append(
                    .init(id: wire.reference.id, subject: .entity(kind: wire.kind.rawValue, name: nil, fields: [])))
                continue
            }
            let stored = states(wire.reference.id, section)
            result.append(
                .init(
                    id: wire.reference.id,
                    subject: .entity(
                        kind: section, name: (stored.after ?? stored.before)?["name"]?.text,
                        fields: fields(from: stored.before, to: stored.after))))
        }
        return result
    }

    private static func entity(_ id: NativeAgentJSON, in section: NativeAgentJSON?, nested: Bool) -> NativeAgentJSON? {
        section?.items?.lazy.map { nested ? $0["debt"] ?? $0 : $0 }.first { $0["id"] == id }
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
