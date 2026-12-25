import Foundation
import SwiftUI
import Testing
import VeyrandiCore
import VeyrandiPresentation

struct NativeCatalogEditorTests {
    private let instant = Date(timeIntervalSince1970: 1_790_208_000)

    @Test func ruleRoundTripKeepsEveryReferenceAndNormalizesInput() throws {
        let book = try LedgerBook(spaceID: SpaceID())
        let conditions: [RuleCondition] = [
            .counterparty(.init(spaceID: book.spaceID, id: .init())),
            .textContains("Market"), .account(.init(spaceID: book.spaceID, id: .init())),
            .currency(.eur), .purpose(.expense),
        ]
        var draft = NativeRuleEditorValues(nil)
        #expect(!draft.canReview)
        draft.conditions = conditions.map(NativeRuleConditionInput.init)
        draft.conditions[1].text = "  Market  "
        draft.conditions[3].currency = " eur "
        draft.excluded = true
        draft.rank = " 2 "
        draft.archived = true
        #expect(draft.canReview)
        let rule = try draft.rule(id: .init(), in: book, at: instant)
        #expect(rule.conditions == conditions)
        #expect(rule.rank == 2 && rule.action.excludedFromReports)
        #expect(rule.metadata.state == .archived)
        let copy = NativeRuleEditorValues(rule)
        #expect(try copy.rule(id: rule.id, in: book, at: instant) == rule)
    }

    @Test func incompleteOrForeignConditionsCannotBeSaved() throws {
        let book = try LedgerBook(spaceID: SpaceID())
        var draft = NativeRuleEditorValues(nil)
        draft.excluded = true
        draft.rank = "two"
        #expect(!draft.canReview)
        #expect(throws: DomainValidationError.invalidValue("rule rank")) {
            try draft.rule(id: .init(), in: book, at: instant)
        }
        draft.rank = "1"
        #expect(throws: DomainValidationError.missingReference("rule payee")) {
            try draft.rule(id: .init(), in: book, at: instant)
        }
        draft.conditions[0].kind = .account
        #expect(throws: DomainValidationError.missingReference("rule account")) {
            try draft.rule(id: .init(), in: book, at: instant)
        }
        draft.conditions[0].account = .init(spaceID: SpaceID(), id: .init())
        #expect(throws: DomainValidationError.scopeMismatch) {
            try draft.rule(id: .init(), in: book, at: instant)
        }
    }

    @Test func categoryAndRulePickersKeepDistinctLabels() {
        func distinct(_ labels: [LocalizedStringKey]) -> Bool {
            labels.indices.allSatisfy { index in !labels.prefix(index).contains(labels[index]) }
        }
        #expect(distinct(CategoryColor.allCases.map { LocalizedStringKey($0.nativeTitle) }))
        #expect(distinct(CategoryIcon.allCases.map { LocalizedStringKey($0.nativeTitle) }))
        #expect(distinct(NativeRuleConditionInput.Kind.allCases.map(\.title)))
    }

    @Test func theIconGroupsOfferEachIconOneTime() {
        #expect([.tag] + CategoryIconGroup.all.flatMap(\.icons) == CategoryIcon.allCases)
    }
}

extension NativeEntrySessionTests {
    @Test func newCatalogItemsKeepTheirIdentityAndDoNotPostARecord() async throws {
        let (entry, _, _) = try await harness()
        let locale = Locale(identifier: "en_US")
        let now = Date(timeIntervalSince1970: 1_790_208_100)
        var category = NativeCatalogEditorRoute(category: nil, locale: locale)
        category.forIncome = true
        let tag = NativeCatalogEditorRoute(tag: nil, locale: locale)
        var payer = NativeCatalogEditorRoute(counterparty: nil, locale: locale)
        payer.forIncome = true
        #expect(payer.title == "Payer" && category.isCategory)
        for (route, label) in [(category, "Sales"), (tag, "Travel"), (payer, "Bookshop")] {
            let read = try #require(entry.ledger.financialRead)
            var values = NativeCatalogEditorValues(route: route)
            values.name = "  \(label)  "
            values.roles = [.merchant]
            let command = try values.command(
                route: route, source: read, deviceID: entry.ledger.deviceID, at: now, operationID: UUID())
            #expect(await entry.ledger.commitOnce(command, expectedBasis: read.basis, at: now))
        }
        let book = try #require(entry.ledger.book)
        let income = try #require(book.catalog.categories.first { $0.id == .init(category.id) })
        #expect(income.name == "Sales" && income.applicability == .income)
        #expect(book.catalog.tags.first { $0.id == .init(tag.id) }?.name == "Travel")
        #expect(book.catalog.counterparties.first { $0.id == .init(payer.id) }?.name == "Bookshop")
        #expect(book.events.isEmpty)
    }
}
