import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiUI

struct NativeAccountRowIdentityTests {
    @Test("Distinct accepted EUR500 and EUR100 identities survive hidden presentation without financial changes")
    func selectedUnitRetainsOriginalNameAndCash() throws {
        let space = SpaceID(), instant = Date(timeIntervalSince1970: 0), device = UUID()
        let day = try FinancialDate(year: 2026, month: 10, day: 15)
        var accepted = try LedgerBook(spaceID: space)
        var references: [ScopedReference<AccountUnit>] = []
        for (name, amount) in [("Salary500more", "500"), ("Refund100less", "100")] {
            let setup = NativeAccountSetup()
            let command = try setup.command(
                .init(name: name, type: .cash, opening: Money(amount, currency: .eur), date: day),
                spaceID: space, deviceID: device, instant: instant)
            accepted = try accepted.applying(command, at: instant).book
            references.append(.init(spaceID: space, id: setup.unitID))
        }
        let original = accepted
        let labels = try references.map {
            try NativeAccountUnitLabel.text(for: $0, in: accepted, hidden: true, locale: .init(identifier: "en_US"))
        }
        #expect(labels == ["Salary•••more · EUR", "Refund•••less · EUR"])
        #expect(Set(labels).count == 2)
        #expect(
            try NativeAccountUnitLabel.text(
                for: references[1], in: accepted, hidden: false, locale: .init(identifier: "en_US"))
                == "Refund100less · EUR")
        #expect(accepted == original)
        let fiveHundred = try Money("500", currency: .eur), hundred = try Money("100", currency: .eur)
        #expect(try accepted.balance(for: references[0], asOf: day).basis == .anchored(fiveHundred))
        #expect(try accepted.balance(for: references[1], asOf: day).basis == .anchored(hundred))
        #expect(accepted.journal.count == 2)
        #expect(accepted.events.isEmpty)
    }
}
