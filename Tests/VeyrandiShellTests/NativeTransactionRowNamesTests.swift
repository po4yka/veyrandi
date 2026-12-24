#if os(iOS)
    import Foundation
    import SwiftUI
    import Testing
    import UIKit
    import VeyrandiCore

    @testable import VeyrandiApplication
    @testable import VeyrandiUI

    @Suite("Names of a record row")
    struct NativeTransactionRowNamesTests {
        @Test("A row with a note as its title keeps the payee in its details")
        func payeeStaysInDetails() throws {
            let fixture = try TransactionQueryFixture()
            let book = try fixture.book()
            let names = NativeTransactionRowNames(event: fixture.expense, book: book, hidden: false)
            #expect(names.title == "Café lunch table 24")
            #expect(names.details.contains("Corner shop"))
        }

        @Test("A transfer names the account it leaves, then the account it enters")
        func transferOrder() throws {
            let space = SpaceID()
            let instant = Date(timeIntervalSince1970: 1_790_208_000)
            let metadata = try RecordMetadata(spaceID: space, createdAt: instant)
            let savings = try Account(metadata: metadata, name: "Savings", type: .bank)
            let checking = try Account(metadata: metadata, name: "Checking", type: .bank)
            let into = try AccountUnit(
                metadata: metadata, account: .init(spaceID: space, id: savings.id), currency: .eur)
            let from = try AccountUnit(
                metadata: metadata, account: .init(spaceID: space, id: checking.id), currency: .eur)
            let money = try Money("40", currency: .eur)
            let component = try EventComponent(metadata: metadata, purpose: .transferPrincipal, amount: money)
            let reference = ScopedReference<EventComponent>(spaceID: space, id: component.id)
            let movements = try [
                AccountMovement(metadata: metadata, component: reference, unit: into, amount: money),
                AccountMovement(metadata: metadata, component: reference, unit: from, amount: money.negated()),
            ]
            let event = try LedgerEvent(
                metadata: metadata,
                dates: .init(financialDate: FinancialDate(year: 2026, month: 9, day: 24), recordedAt: instant),
                content: .init(components: [component], movements: movements))
            let book = try LedgerBook(
                spaceID: space, accounts: [savings, checking], units: [into, from], events: [event], catalog: .init())
            let names = NativeTransactionRowNames(event: event, book: book, hidden: false)
            #expect(names.account == "Checking → Savings")
            let hidden = NativeTransactionRowNames(event: event, book: book, hidden: true)
            #expect(hidden.account == NativeNameMask.name("Checking → Savings", hidden: true))
            let mirrored = NativeTransactionRowNames(
                event: event, book: book, hidden: false, direction: .rightToLeft)
            #expect(mirrored.account == "\u{200F}Checking \u{200F}←\u{200F} Savings")
        }

        @MainActor private func importedRow(note: String, hidden: Bool) throws -> Data {
            let row = NativeImportRow(
                id: "1", state: .ready, date: nil, amount: nil, isIncome: false, purpose: .expense, account: nil,
                transfer: nil, category: nil, counterparty: nil, note: note, repeatNotRecognized: false)
            let locale = Locale(identifier: "en_US")
            let renderer = ImageRenderer(
                content: NativeBankImportRowView(
                    row: row, accountName: "Everyday", hidden: hidden, locale: locale, included: nil
                )
                .frame(width: 360)
                .environment(\.locale, locale))
            return try #require(renderer.uiImage?.pngData())
        }

        @Test("An imported row shows no note while amounts are hidden")
        @MainActor func aHiddenImportedRowShowsNoNote() throws {
            let note = "Call the dentist"
            #expect(try importedRow(note: note, hidden: true) == importedRow(note: "", hidden: true))
            #expect(try importedRow(note: note, hidden: false) != importedRow(note: "", hidden: false))
        }
    }
#endif
