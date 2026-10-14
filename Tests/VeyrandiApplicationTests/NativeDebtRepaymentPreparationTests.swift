import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeDebtRepaymentPreparationTests {
    @Test func exactOriginalReviewedActualKeepsBasisAndStableInputIdentities() throws {
        let fixture = try NativeEntryFixture()
        let setup = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        let debt = try Debt(
            metadata: .init(spaceID: fixture.space, createdAt: fixture.instant),
            definition: .init(name: "Personal loan", direction: .owed, principal: Money("100", currency: .eur)))
        let owner = try DebtPlan(debt: debt, opened: fixture.day, policy: .init(accrual: .interestFree))
        let book = try setup.applying(fixture.command("debt", [.debt(owner)]), at: fixture.instant).book
        let source = try #require(book.capital.debts.first)
        let read = try fixture.read(book)
        var input = NativeDebtRepaymentInput(source: source, cutoff: fixture.day, timeZoneIdentifier: "UTC")
        #expect(input.unit == nil)
        input.unit = .init(spaceID: fixture.space, id: fixture.sourceUnit.id)
        let amounts = try DebtSettlementAmounts(
            principal: Money("70", currency: .eur),
            interest: Money("0", currency: .eur), fees: Money("0", currency: .eur),
            actualMoney: Money("70", currency: .eur))
        let prepared = try NativeDebtRepaymentPreparation.prepare(
            input, amounts: .init(principal: amounts.principal, interest: amounts.interest, fees: amounts.fees),
            read: read,
            deviceID: fixture.device, at: fixture.instant)
        #expect(prepared.expectedBasis == read.basis)
        #expect(prepared.command.identity.operationID == input.operationID)
        #expect(prepared.review.event.id == input.eventID)
        #expect(prepared.review.settlement.settlement.id == input.settlementID)
        #expect(prepared.projection.after.principal.value == ExactRational(try ExactDecimal("30")))
        let accepted = try book.applying(prepared.command, at: fixture.instant).book
        #expect(accepted.events.count == 1)
        #expect(accepted.capital.debts[0].settlements.count == 1)
    }
    @Test func explicitInterestAndFeePortionsRemainSeparateActuals() throws {
        let fixture = try NativeEntryFixture()
        let setup = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        let debt = try Debt(
            metadata: .init(spaceID: fixture.space, createdAt: fixture.instant),
            definition: .init(name: "Personal loan", direction: .owed, principal: Money("100", currency: .eur)))
        let owner = try DebtPlan(debt: debt, opened: fixture.day, policy: .init(accrual: .interestFree))
        let book = try setup.applying(fixture.command("debt", [.debt(owner)]), at: fixture.instant).book
        let source = try #require(book.capital.debts.first)
        let read = try fixture.read(book)
        var input = NativeDebtRepaymentInput(source: source, cutoff: fixture.day, timeZoneIdentifier: "UTC")
        input.unit = .init(spaceID: fixture.space, id: fixture.sourceUnit.id)
        input.confirmedOverpayment = true
        let payment = try NativeDebtRepaymentAmounts(
            principal: Money("70", currency: .eur),
            interest: Money("2", currency: .eur), fees: Money("1", currency: .eur))
        let prepared = try NativeDebtRepaymentPreparation.prepare(
            input, amounts: payment, read: read,
            deviceID: fixture.device, at: fixture.instant)
        #expect(prepared.review.event.components.map(\.purpose) == [.debtPrincipal, .interest, .fee])
        #expect(prepared.review.settlement.actualParts.map(\.portion) == [.principal, .interest, .fees])
        #expect(prepared.projection.requiresOverpaymentConfirmation)
        let accepted = try book.applying(prepared.command, at: fixture.instant).book
        #expect(
            try accepted.balance(for: fixture.sourceOpening.accountUnit, asOf: fixture.day).basis
                == .anchored(Money("427", currency: .eur)))
        let duplicate = try NativeDebtRepaymentPreparation.prepare(
            input, amounts: payment, read: read, deviceID: fixture.device, at: fixture.instant)
        #expect(prepared == duplicate)
    }

    @Test func missingAccountChangedOwnerAndChangedDayNeverProduceNewAuthority() throws {
        let fixture = try NativeEntryFixture()
        let setup = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        let debt = try Debt(
            metadata: .init(spaceID: fixture.space, createdAt: fixture.instant),
            definition: .init(name: "Personal loan", direction: .owed, principal: Money("100", currency: .eur)))
        let source = try DebtPlan(debt: debt, opened: fixture.day, policy: .init(accrual: .interestFree))
        let read = try fixture.read(setup)
        let payment = try NativeDebtRepaymentAmounts(
            principal: Money("70", currency: .eur),
            interest: Money("0", currency: .eur), fees: Money("0", currency: .eur))
        var input = NativeDebtRepaymentInput(source: source, cutoff: fixture.day, timeZoneIdentifier: "UTC")
        #expect(throws: DomainValidationError.invalidState("debt repayment account unavailable")) {
            try NativeDebtRepaymentPreparation.prepare(
                input, amounts: payment, read: read,
                deviceID: fixture.device, at: fixture.instant)
        }
        input.unit = .init(spaceID: fixture.space, id: fixture.sourceUnit.id)
        #expect(throws: DomainValidationError.conflict) {
            try NativeDebtRepaymentPreparation.prepare(
                input, amounts: payment, read: read,
                deviceID: fixture.device, at: fixture.instant)
        }
        #expect(throws: DomainValidationError.invalidState("debt repayment review date changed")) {
            try NativeDebtRepaymentPreparation.prepare(
                input, amounts: payment, read: read,
                deviceID: fixture.device, at: fixture.instant.addingTimeInterval(86400))
        }
    }

    @Test func receivableRepaymentRaisesChosenCashWithoutRelabellingPrincipal() throws {
        let fixture = try NativeEntryFixture()
        let setup = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        let debt = try Debt(
            metadata: .init(spaceID: fixture.space, createdAt: fixture.instant),
            definition: .init(name: "Money lent", direction: .receivable, principal: Money("100", currency: .eur)))
        let owner = try DebtPlan(debt: debt, opened: fixture.day, policy: .init(accrual: .interestFree))
        let book = try setup.applying(fixture.command("receivable", [.debt(owner)]), at: fixture.instant).book
        let source = try #require(book.capital.debts.first)
        let read = try fixture.read(book)
        var input = NativeDebtRepaymentInput(source: source, cutoff: fixture.day, timeZoneIdentifier: "UTC")
        input.unit = .init(spaceID: fixture.space, id: fixture.sourceUnit.id)
        let payment = try NativeDebtRepaymentAmounts(
            principal: Money("70", currency: .eur),
            interest: Money("0", currency: .eur), fees: Money("0", currency: .eur))
        let prepared = try NativeDebtRepaymentPreparation.prepare(
            input, amounts: payment, read: read,
            deviceID: fixture.device, at: fixture.instant)
        let actual = try #require(prepared.review.event.movements.first)
        let incoming = try Money("70", currency: .eur)
        #expect(actual.amount == incoming)
        let accepted = try book.applying(prepared.command, at: fixture.instant).book
        #expect(
            try accepted.balance(for: fixture.sourceOpening.accountUnit, asOf: fixture.day).basis
                == .anchored(Money("570", currency: .eur)))
        let remaining = try ExactRational(ExactDecimal("30"))
        #expect(prepared.projection.after.principal.value == remaining)
        #expect(prepared.review.source.debt.definition.direction == .receivable)
    }

}
