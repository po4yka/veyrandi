#if os(iOS)
    import Foundation
    import Testing
    import VeyrandiApplication
    import VeyrandiCore

    @testable import VeyrandiUI

    struct NativeRuleSummaryTests {
        private let space = SpaceID()
        private let locale = Locale(identifier: "en_US")

        private func metadata(_ state: LifecycleState = .active) throws -> RecordMetadata {
            try .init(spaceID: space, createdAt: Date(timeIntervalSince1970: 1_790_208_000), state: state)
        }

        private func book(_ operations: [LedgerCommandOperation]) throws -> LedgerBook {
            let command = try LedgerCommand(
                identity: CommandIdentity(payloadDigest: "rules"), operations: operations, authorDeviceID: UUID(),
                detailedHistory: false)
            return try LedgerBook(spaceID: space).applying(command, at: Date(timeIntervalSince1970: 1_790_208_000)).book
        }

        @Test func aRuleShowsItsConditionsAndTheCategoryFirst() throws {
            let food = try VeyrandiCore.Category(metadata: metadata(), name: "Food", color: .housing)
            let home = try Tag(metadata: metadata(), name: "Home"),
                shop = try Counterparty(metadata: metadata(), name: "Corner shop")
            let rule = try ClassificationRule(
                metadata: metadata(), rank: 1,
                conditions: [
                    .counterparty(.init(spaceID: space, id: shop.id)), .purpose(.expense), .currency(.eur),
                    .textContains("shop"),
                ],
                action: .init(
                    category: .init(spaceID: space, id: food.id), tags: [.init(spaceID: space, id: home.id)],
                    excludedFromReports: true))
            let book = try book([.category(food), .tag(home), .counterparty(shop), .rule(rule)])
            let summary = NativeRuleSummary(rule, in: book, hidden: false, locale: locale)
            #expect(summary.conditions.map(\.value) == ["Corner shop", "Expense", "EUR", "“shop”"])
            #expect(summary.outcomes.map(\.value) == ["Food", "Home", "Excluded from reports"])
            #expect(summary.outcomes.first?.identity == .of(food))
            #expect(summary.marks == [.letters("CS"), .symbol("arrow.up.right"), .letters("+2")])
            let egypt = NativeRuleSummary(rule, in: book, hidden: false, locale: Locale(identifier: "ar_EG"))
            #expect(egypt.marks.last == .letters("\u{061C}+٢"))
            #expect(NativeRuleSummary.categories(of: shop, in: book).map(\.id) == [food.id])
        }

        @Test func aHiddenRuleTellsNothingAboutItsContent() throws {
            let food = try VeyrandiCore.Category(metadata: metadata(), name: "Food", color: .housing)
            let rule = try ClassificationRule(
                metadata: metadata(), rank: 1, conditions: [.currency(.eur), .textContains("shop")],
                action: .init(category: .init(spaceID: space, id: food.id)))
            let summary = try NativeRuleSummary(
                rule, in: book([.category(food), .rule(rule)]), hidden: true, locale: locale)
            #expect(summary.marks.count == 1)
            #expect(summary.outcomes.map(\.identity) == [.uncategorized])
            #expect(summary.spoken(Localizer(locale: locale)) == "Rule")
        }

        @Test func anArchivedRuleDoesNotMarkItsPayee() throws {
            let food = try VeyrandiCore.Category(metadata: metadata(), name: "Food", color: .housing)
            let shop = try Counterparty(metadata: metadata(), name: "Corner shop")
            let rule = try ClassificationRule(
                metadata: metadata(.archived), rank: 1, conditions: [.counterparty(.init(spaceID: space, id: shop.id))],
                action: .init(category: .init(spaceID: space, id: food.id)))
            let book = try book([.category(food), .counterparty(shop), .rule(rule)])
            #expect(!NativeRuleSummary(rule, in: book, hidden: false, locale: locale).active)
            #expect(NativeRuleSummary.categories(of: shop, in: book).isEmpty)
        }

        @Test func aRuleWithNoConditionsTakesEachNewRecord() throws {
            let every = try ClassificationRule(
                metadata: metadata(), rank: 1, conditions: [], action: .init(excludedFromReports: true))
            let summary = try NativeRuleSummary(every, in: LedgerBook(spaceID: space), hidden: false, locale: locale)
            #expect(summary.conditions.map(\.value) == ["New record"])
            #expect(summary.outcomes.map(\.symbol) == ["eye.slash"])
        }

        @Test func aRuleOfAnAbsentAccountSaysSo() throws {
            let account = ScopedReference<Account>(spaceID: space, id: .init(UUID()))
            let rule = try ClassificationRule(
                metadata: metadata(), rank: 1, conditions: [.account(account)],
                action: .init(excludedFromReports: true))
            let summary = try NativeRuleSummary(rule, in: LedgerBook(spaceID: space), hidden: false, locale: locale)
            #expect(summary.spoken(Localizer(locale: locale)).hasPrefix("Account Unavailable, Then set"))
        }

        @Test func aPayeeMarkUsesTheLettersOfItsName() {
            #expect(NativeRuleMark.payee("Пятёрочка", locale: locale) == .letters("Пя"))
            #expect(NativeRuleMark.payee("yandex plus", locale: locale) == .letters("YP"))
            #expect(NativeRuleMark.payee("•-Eleven", locale: locale) == .letters("El"))
            #expect(NativeRuleMark.payee("•••", locale: locale) == .symbol("storefront"))
        }
    }
#endif
