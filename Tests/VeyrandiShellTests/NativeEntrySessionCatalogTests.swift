import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

extension NativeEntrySessionTests {
    @Test func catalogReviewAndTemplateUseDoNotPostAnEvent() async throws {
        let (entry, _, _) = try await harness()
        let ledger = entry.ledger
        let day = try #require(entry.draft?.date)
        let read = try #require(ledger.financialRead)
        let locale = Locale(identifier: "en_US")
        let route = NativeCatalogEditorRoute(template: nil, locale: locale)
        var values = NativeCatalogEditorValues(route: route)
        values.name = "Bus"
        values.template.selectCurrency(.eur)
        values.template.amount = "12.50"
        values.template.note = "City"
        let now = Date()
        let command = try values.command(
            route: route, source: read, deviceID: ledger.deviceID, at: now, operationID: UUID())
        #expect(ledger.book?.catalog.templates.isEmpty == true)
        #expect(await ledger.commitOnce(command, expectedBasis: read.basis, at: now))
        let template = try #require(ledger.book?.catalog.templates.first)
        let first = NativeEntrySession(ledger: ledger)
        await first.loadDrafts()
        await first.startTemplate(template, date: day, locale: locale)
        let second = NativeEntrySession(ledger: ledger)
        await second.loadDrafts()
        await second.startTemplate(template, date: day, locale: locale)
        let draft = try #require(first.draft)
        let copy = try #require(second.draft)
        #expect(draft.operationID != copy.operationID)
        #expect(draft.note == "City" && draft.amountText == "12.50")
        #expect(copy.date == day && copy.namedTemplate?.id == template.id)
        #expect(ledger.book?.events.isEmpty == true)
    }

    @Test func changingTemplateCurrencyClearsTheIncompatibleAmount() async throws {
        let (entry, _, _) = try await harness()
        let book = try #require(entry.ledger.book)
        let account = try #require(book.units.first)
        var input = NativeTemplateEditorValues(nil, locale: .init(identifier: "ru_RU"))
        input.selectCurrency(.usd)
        input.amount = "37,50"
        input.selectAccount(.init(spaceID: book.spaceID, id: account.id), in: book)
        #expect(input.amount.isEmpty)
        #expect(input.currency == .eur)
        #expect(input.canReview)
        let template = try input.value(
            name: "Coffee", id: .init(), metadata: .init(spaceID: book.spaceID, createdAt: Date()))
        #expect(template.candidate.amount == nil)
        #expect(template.currency == .eur)
    }
}
