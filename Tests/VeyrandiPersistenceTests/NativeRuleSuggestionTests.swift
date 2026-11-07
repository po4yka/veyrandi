import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeRuleSuggestionTests {
    @Test func lowestRankConflictAndArchiveAreVisibleAndOrderIndependent() throws {
        let fixture = try NativeLedgerFixture()
        let metadata = try RecordMetadata(spaceID: fixture.space, createdAt: fixture.instant)
        let first = try VeyrandiCore.Category(metadata: metadata, name: "Food", color: .housing)
        let second = try VeyrandiCore.Category(metadata: metadata, name: "Travel", color: .housing)
        let payee = try Counterparty(metadata: metadata, name: "Exact shop")
        let payeeRef = ScopedReference<Counterparty>(spaceID: fixture.space, id: payee.id)
        let conditions: [RuleCondition] = [
            .counterparty(payeeRef), .account(.init(spaceID: fixture.space, id: fixture.source.id)),
            .currency(.eur), .purpose(.expense),
        ]
        let firstAction = RuleAction(category: .init(spaceID: fixture.space, id: first.id))
        let secondAction = RuleAction(category: .init(spaceID: fixture.space, id: second.id))
        let one = try ClassificationRule(
            metadata: metadata, rank: 10, conditions: conditions, action: firstAction)
        let two = try ClassificationRule(
            metadata: metadata, rank: 10, conditions: conditions, action: secondAction)
        let winner = try ClassificationRule(
            metadata: metadata, rank: 0, conditions: conditions, action: firstAction)
        let archived = try ClassificationRule(
            metadata: .init(spaceID: fixture.space, createdAt: fixture.instant, state: .archived),
            rank: -1, conditions: conditions, action: secondAction)
        let seed = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant)
            .book
        func book(_ rules: [ClassificationRule]) throws -> LedgerBook {
            try .init(
                spaceID: fixture.space, accounts: seed.accounts, units: seed.units, openings: seed.openings,
                catalog: .init(categories: [first, second], counterparties: [payee], rules: rules))
        }
        var draft = NativeEntryDraft(spaceID: fixture.space, date: fixture.day)
        draft.source = .init(spaceID: fixture.space, id: fixture.sourceUnit.id)
        draft.counterparty = payeeRef
        #expect(try NativeRuleSuggestion.resolve(draft, in: book([one, two])) == .conflict)
        #expect(try NativeRuleSuggestion.resolve(draft, in: book([two, one])) == .conflict)
        #expect(throws: DomainValidationError.conflict) {
            try NativeEntryPreparation.prepare(
                draft, amounts: .init(amount: Money("5", currency: .eur)), read: fixture.read(book([one, two])),
                deviceID: fixture.device, instant: fixture.instant)
        }
        draft.ruleChoiceConfirmed = true
        let manual = try NativeEntryPreparation.prepare(
            draft, amounts: .init(amount: Money("5", currency: .eur)), read: fixture.read(book([one, two])),
            deviceID: fixture.device, instant: fixture.instant)
        let accepted = try book([one, two]).applying(manual.command, at: fixture.instant).book
        #expect(accepted.events.count == 1)
        #expect(accepted.events.first?.content.classifications.isEmpty == true)
        draft.ruleChoiceConfirmed = false
        #expect(
            try NativeRuleSuggestion.resolve(draft, in: book([one, archived, two, winner]))
                == .suggested(firstAction))
        #expect(try NativeRuleSuggestion.resolve(draft, in: book([archived])) == .none)
        let sourceRule = try ClassificationRule(
            metadata: metadata, rank: 10, conditions: conditions,
            action: .init(accountUnit: .init(spaceID: fixture.space, id: fixture.sourceUnit.id)))
        let destinationRule = try ClassificationRule(
            metadata: metadata, rank: 10, conditions: conditions,
            action: .init(accountUnit: .init(spaceID: fixture.space, id: fixture.destinationUnit.id)))
        #expect(try NativeRuleSuggestion.resolve(draft, in: book([sourceRule, destinationRule])) == .conflict)
        draft.counterparty = nil
        #expect(try NativeRuleSuggestion.resolve(draft, in: book([one])) == .none)
        draft.counterparty = payeeRef
        draft.kind = .income
        #expect(try NativeRuleSuggestion.resolve(draft, in: book([one])) == .none)
    }

    @Test func accountRuleDoesNotReinterpretExistingMoneyInput() throws {
        let fixture = try NativeLedgerFixture()
        let metadata = try RecordMetadata(spaceID: fixture.space, createdAt: fixture.instant)
        let payee = try Counterparty(metadata: metadata, name: "Exact shop")
        let usd = try AccountUnit(
            metadata: metadata, account: .init(spaceID: fixture.space, id: fixture.destination.id), currency: .usd)
        let reference = ScopedReference<AccountUnit>(spaceID: fixture.space, id: usd.id)
        let rule = try ClassificationRule(
            metadata: metadata, rank: 1, conditions: [.counterparty(.init(spaceID: fixture.space, id: payee.id))],
            action: .init(accountUnit: reference))
        let seed = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        let book = try LedgerBook(
            spaceID: fixture.space, accounts: seed.accounts, units: seed.units + [usd], openings: seed.openings,
            catalog: .init(counterparties: [payee], rules: [rule]))
        var draft = NativeEntryDraft(spaceID: fixture.space, date: fixture.day)
        draft.source = .init(spaceID: fixture.space, id: fixture.sourceUnit.id)
        draft.counterparty = .init(spaceID: fixture.space, id: payee.id)
        draft.amountText = "12.30"; draft.receivedText = "11.00"; draft.feeText = "1.00"; draft.rateText = "0.90"
        let changed = try NativeRuleSuggestion.applying(to: draft, in: book)
        #expect(changed.source == reference)
        #expect(changed.amountText.isEmpty)
        #expect(changed.receivedText.isEmpty)
        #expect(changed.feeText.isEmpty)
        #expect(changed.rateText.isEmpty)
        #expect(book.events.isEmpty)
    }

    @Test func payeeTextIgnoresCaseAndAccentsAndArchivedResultsStayUnavailable() throws {
        let fixture = try NativeLedgerFixture()
        let metadata = try RecordMetadata(spaceID: fixture.space, createdAt: fixture.instant)
        let payee = try Counterparty(metadata: metadata, name: "Café ÉTÉ")
        let category = try VeyrandiCore.Category(metadata: metadata, name: "Food", color: .housing)
        let reference = ScopedReference<VeyrandiCore.Category>(spaceID: fixture.space, id: category.id)
        let rule = try ClassificationRule(
            metadata: metadata, rank: 1, conditions: [.textContains("cafe ete")], action: .init(category: reference))
        let seed = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        func book(_ value: VeyrandiCore.Category) throws -> LedgerBook {
            try .init(
                spaceID: fixture.space, accounts: seed.accounts, units: seed.units, openings: seed.openings,
                catalog: .init(categories: [value], counterparties: [payee], rules: [rule]))
        }
        var draft = NativeEntryDraft(spaceID: fixture.space, date: fixture.day)
        draft.source = .init(spaceID: fixture.space, id: fixture.sourceUnit.id)
        draft.counterparty = .init(spaceID: fixture.space, id: payee.id)
        #expect(try NativeRuleSuggestion.resolve(draft, in: book(category)) == .suggested(rule.action))
        let archived = try VeyrandiCore.Category(
            id: category.id,
            metadata: .init(spaceID: fixture.space, createdAt: fixture.instant, state: .archived),
            name: category.name, color: .housing)
        #expect(try NativeRuleSuggestion.resolve(draft, in: book(archived)) == .unavailable)
        draft.counterparty = nil
        #expect(try NativeRuleSuggestion.resolve(draft, in: book(category)) == .none)
    }
}
