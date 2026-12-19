import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeStarterCategoryTests {
    private let fixture: NativeEntryFixture

    init() throws {
        fixture = try NativeEntryFixture()
    }

    private func terms(starter: [NativeStarterCategory: String]) throws -> NativeAccountTerms {
        try NativeAccountTerms(
            name: "Card", type: .bank, opening: Money("0", currency: .eur), date: fixture.day, starter: starter)
    }

    private func book(after setup: NativeAccountSetup, _ terms: NativeAccountTerms) throws -> LedgerBook {
        let command = try setup.command(terms, spaceID: fixture.space, deviceID: UUID(), instant: fixture.instant)
        return try LedgerBook(spaceID: fixture.space).applying(command, at: fixture.instant).book
    }

    @Test func theFirstAccountBringsExpenseAndIncomeCategories() throws {
        let names = Dictionary(uniqueKeysWithValues: NativeStarterCategory.allCases.map { ($0, "\($0)") })
        let categories = try book(after: NativeAccountSetup(), terms(starter: names)).catalog.categories
        #expect(categories.count == NativeStarterCategory.allCases.count)
        #expect(categories.contains { $0.applicability == .income && $0.name == "salary" })
        #expect(categories.filter { $0.applicability == .expense }.count == 6)
    }

    @Test func anAccountWithNoStarterNamesAddsNoCategory() throws {
        #expect(try book(after: NativeAccountSetup(), terms(starter: [:])).catalog.categories.isEmpty)
    }

    @Test func aRetryMakesTheSameCommand() throws {
        let setup = NativeAccountSetup()
        let names: [NativeStarterCategory: String] = [.groceries: "Groceries", .salary: "Salary"]
        let first = try setup.command(
            terms(starter: names), spaceID: fixture.space, deviceID: UUID(), instant: fixture.instant)
        let again = try setup.command(
            terms(starter: names), spaceID: fixture.space, deviceID: UUID(), instant: fixture.instant)
        #expect(first.operations == again.operations)
    }
}
