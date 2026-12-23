import VeyrandiCore

public extension NativeAnalysisPrepared {
    var conversationValues: [NativeConversationValue] {
        var values: [NativeConversationValue] = []
        var nextID: String { "v\(values.count + 1)" }
        func add(_ kind: NativeConversationValueKind, _ name: String, _ money: Money, item: String? = nil) {
            values.append(.init(id: nextID, kind: kind, name: name, money: money, records: [], item: item))
        }
        func addSpending(
            _ kind: NativeConversationValueKind, _ money: Money, estimated: Bool,
            category: NativeSpendingCategoryFact? = nil
        ) {
            values.append(
                .init(
                    id: nextID, kind: kind, name: category?.name ?? "", money: money, records: category?.events ?? [],
                    estimated: estimated))
        }
        if let work = request.spending.period.workComparison {
            return [.init(id: "v1", kind: .workCost, name: "", money: work.cost, records: [], work: work)]
        }
        if let forecast = spending.forecast {
            add(.subscriptionYear, "", forecast.total)
            let first = spending.window.current.start
            for (offset, amount) in forecast.months.enumerated() {
                let index = first.month - 1 + offset
                let month = index % 12 + 1
                let name = "\(first.year + index / 12)-" + (month < 10 ? "0" : "") + String(month)
                add(.subscriptionMonth, name, amount)
            }
            return values
        }
        for fact in facts {
            if case .anchored(let amount) = fact.balance { add(.balance, fact.accountName, amount) }
        }
        if let totals = spending.totals {
            addSpending(.totalCurrent, totals.current, estimated: totals.estimates.current)
            addSpending(.totalPrevious, totals.previous, estimated: totals.estimates.previous)
        }
        for fact in spending.offered {
            let estimates = fact.amounts.estimates
            addSpending(.spendingCurrent, fact.current, estimated: estimates.current, category: fact)
            addSpending(.spendingPrevious, fact.previous, estimated: estimates.previous, category: fact)
            addSpending(.spendingChange, fact.change, estimated: estimates.change, category: fact)
        }
        if case .weeks = request.spending.period, let totals = spending.totals {
            addSpending(.totalChange, totals.change, estimated: totals.estimates.change)
        }
        for budget in conversation.budgets {
            add(.budgetLimit, budget.name, budget.limit, item: budget.id)
            add(.budgetSpent, budget.name, budget.spent, item: budget.id)
        }
        for charge in conversation.subscriptions {
            add(.subscriptionCharge, charge.name, charge.amount, item: charge.id)
        }
        for charge in conversation.planned { add(.plannedPayment, charge.name, charge.amount, item: charge.id) }
        return values
    }

    var conversationInput: NativeConversationInput {
        .init(
            question: request.conversation.question, language: request.language, context: conversation,
            values: conversationValues, window: spending.window, modelID: model.modelID, provider: model.provider,
            credentialHandle: model.keyHandle, forecast: spending.forecast)
    }

    func answer(_ reply: NativeConversationReply) throws -> NativeConversationAnswer {
        guard !reply.sentences.isEmpty, reply.sentences.count <= 24 else {
            throw NativeAnalysisFailure.invalidOutput
        }
        let values = conversationValues
        let checker = NativeConversationAmountCheck(
            values: values, context: conversation, window: spending.window, forecast: spending.forecast,
            language: request.language)
        let sentences = try reply.sentences.map { try checker.sentence($0) }
        return .init(sentences: sentences, changes: try changes(reply.changes, context: conversation))
    }

    private func changes(
        _ proposed: [NativeConversationReply.Change], context: NativeConversationContext
    ) throws -> [NativeConversationChange] {
        guard Set(proposed.map(\.record)).count == proposed.count else { throw NativeAnalysisFailure.invalidOutput }
        return try proposed.compactMap { change in
            guard let record = context.records.first(where: { $0.id == change.record }) else {
                throw NativeAnalysisFailure.invalidOutput
            }
            guard let edit = try Self.edit(change, record: record, context: context) else { return nil }
            return .init(id: record.id, record: record.event, expectedRevision: record.revision, edit: edit)
        }
    }

    private static func edit(
        _ change: NativeConversationReply.Change, record: NativeConversationRecord, context: NativeConversationContext
    ) throws -> NativeConversationChange.Edit? {
        switch change.kind {
        case "category":
            guard change.tags.isEmpty, change.account.isEmpty else { throw NativeAnalysisFailure.invalidOutput }
            var after: ScopedReference<VeyrandiCore.Category>?
            if !change.category.isEmpty {
                guard let category = context.categories.first(where: { $0.id == change.category }) else {
                    throw NativeAnalysisFailure.invalidOutput
                }
                after = category.category
            }
            return after == record.category ? nil : .category(before: record.category, after: after)
        case "tags":
            guard change.category.isEmpty, change.account.isEmpty, !change.tags.isEmpty,
                Set(change.tags).count == change.tags.count
            else { throw NativeAnalysisFailure.invalidOutput }
            let tags = try change.tags.map { id in
                guard let tag = context.tags.first(where: { $0.id == id }) else {
                    throw NativeAnalysisFailure.invalidOutput
                }
                return tag
            }
            let joining = tags.filter { !record.tags.contains($0.tag) }
            return joining.isEmpty ? nil : .addTags(joining)
        case "account":
            guard change.category.isEmpty, change.tags.isEmpty,
                let target = context.accounts.first(where: { $0.id == change.account }),
                let source = context.accounts.first(where: { $0.unit == record.unit }),
                target.currency == source.currency
            else { throw NativeAnalysisFailure.invalidOutput }
            return target == source ? nil : .account(source: source, target: target)
        default:
            throw NativeAnalysisFailure.invalidOutput
        }
    }
}
