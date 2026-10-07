import Testing
import VeyrandiCore

@Suite struct BillReviewTests {
    // F490
    @Test func billActualAfterCutoffReturnsGapNotThrow() throws {
        let fixture = try LifeReviewFixture()
        let future = try FinancialDate(year: 2026, month: 10, day: 10)
        let parts = try fixture.parts(actualDate: future)
        let read = fixture.read(parts, source: try fixture.source([parts.event]))
        let result = try LifeCalculationEngine.bill(read, currentReadBasis: fixture.base.basis)
        #expect(result.value == nil)
        #expect(result.gaps == ["bill-future-actual"])
    }

    @Test func billActualOnCutoffHasSummaryAndNoGap() throws {
        let fixture = try LifeReviewFixture()
        let parts = try fixture.parts()
        let read = fixture.read(parts, source: try fixture.source([parts.event]))
        let result = try LifeCalculationEngine.bill(read, currentReadBasis: fixture.base.basis)
        #expect(result.value?.receivable.value == (try ExactRational(ExactDecimal("40"))))
        #expect(result.gaps.isEmpty)
    }

    // G-life-2
    @Test func twoBillsCannotOverClaimOneReceivableDebt() throws {
        let fixture = try LifeReviewFixture()
        let debt = try fixture.debt(principal: "100")
        let first = try fixture.parts(personal: "20", shared: "80", debt: debt)
        let second = try fixture.parts(personal: "20", shared: "80", debt: debt)
        let source = try fixture.source([first.event, second.event])
        let reads = [first, second].map { fixture.read($0, source: source, debts: [debt]) }
        for read in reads { _ = try LifeCalculationEngine.bill(read, currentReadBasis: fixture.base.basis) }
        #expect(throws: DomainValidationError.outOfRange("bill receivable coverage")) {
            try LifeCalculationEngine.validateBillPortfolio(reads, currentReadBasis: fixture.base.basis)
        }
    }

    @Test func billsWithinTheDebtPrincipalPassPortfolioValidation() throws {
        let fixture = try LifeReviewFixture()
        let debt = try fixture.debt(principal: "100")
        let first = try fixture.parts(personal: "60", shared: "40", debt: debt)
        let second = try fixture.parts(personal: "40", shared: "60", debt: debt)
        let source = try fixture.source([first.event, second.event])
        let reads = [first, second].map { fixture.read($0, source: source, debts: [debt]) }
        try LifeCalculationEngine.validateBillPortfolio(reads, currentReadBasis: fixture.base.basis)
    }

    @Test func portfolioRejectsTheSameBillTwice() throws {
        let fixture = try LifeReviewFixture()
        let parts = try fixture.parts()
        let read = fixture.read(parts, source: try fixture.source([parts.event]))
        #expect(throws: DomainValidationError.duplicateIdentity) {
            try LifeCalculationEngine.validateBillPortfolio([read, read], currentReadBasis: fixture.base.basis)
        }
    }

    // F818
    @Test func receivedAndForgivenSettlementsCannotExceedTheShare() throws {
        let fixture = try LifeReviewFixture()
        let parts = try fixture.parts()
        let receipt = try fixture.receipt("50")
        let source = try fixture.source([parts.event, receipt])
        let tooMuch = try fixture.received(parts.shared, "41", actual: receipt)
        #expect(throws: DomainValidationError.outOfRange("bill share settlement")) {
            try LifeCalculationEngine.bill(
                fixture.read(parts, source: source, settlements: [tooMuch]), currentReadBasis: fixture.base.basis)
        }
        let received = try fixture.received(parts.shared, "30", actual: receipt)
        let forgiven = try BillSettlement(
            metadata: fixture.base.metadata, share: .init(spaceID: fixture.space, id: parts.shared.id),
            date: fixture.base.day, amount: Money("11", currency: .usd), kind: .forgiven(reason: "Agreement"))
        #expect(throws: DomainValidationError.outOfRange("bill share settlement")) {
            try LifeCalculationEngine.bill(
                fixture.read(parts, source: source, settlements: [received, forgiven]),
                currentReadBasis: fixture.base.basis)
        }
    }

    @Test func inactiveBillIsRejected() throws {
        let fixture = try LifeReviewFixture()
        let parts = try fixture.parts()
        let trashed = try RecordMetadata(
            spaceID: fixture.space, createdAt: fixture.base.metadata.createdAt,
            state: .trashed(removedAt: fixture.base.metadata.createdAt))
        let bill = try SplitBill(
            id: parts.bill.id, metadata: trashed, name: "Removed bill", actual: parts.bill.actual,
            total: parts.bill.total)
        let live = fixture.read(parts, source: try fixture.source([parts.event]))
        let read = BillCalculationRead(
            source: live.source, bill: bill, parties: live.parties, shares: live.shares)
        #expect(throws: DomainValidationError.invalidState("inactive bill")) {
            try LifeCalculationEngine.bill(read, currentReadBasis: fixture.base.basis)
        }
    }

    @Test(arguments: ["purpose", "total"])
    func billActualMustBeTheExpenseOfTheBillTotal(_ mismatch: String) throws {
        let fixture = try LifeReviewFixture()
        let base = fixture.base
        let parts = try fixture.parts()
        let event: LedgerEvent
        if mismatch == "purpose" {
            let money = try Money("100", currency: .usd)
            let component = try EventComponent(metadata: base.metadata, purpose: .income, amount: money)
            let movement = try AccountMovement(
                metadata: base.metadata, component: .init(spaceID: fixture.space, id: component.id), unit: base.unit,
                amount: money)
            event = try LedgerEvent(
                metadata: base.metadata, dates: .init(financialDate: base.day),
                content: .init(components: [component], movements: [movement]))
        } else {
            event = try base.expense("90")
        }
        let component = try #require(event.components.first)
        let bill = try SplitBill(
            id: parts.bill.id, metadata: base.metadata, name: "Synthetic bill",
            actual: .init(spaceID: fixture.space, id: component.id), total: parts.bill.total)
        let live = fixture.read(parts, source: try fixture.source([event]))
        let read = BillCalculationRead(
            source: live.source, bill: bill, parties: live.parties, shares: live.shares)
        #expect(throws: DomainValidationError.invalidValue("bill actual cost")) {
            try LifeCalculationEngine.bill(read, currentReadBasis: base.basis)
        }
    }

    @Test func billCurrencyWithoutRateReturnsRateGap() throws {
        let fixture = try LifeReviewFixture()
        let base = fixture.base
        let eurAccount = try Account(metadata: base.metadata, name: "Euro account", type: .bank)
        let eurUnit = try AccountUnit(
            metadata: base.metadata, account: .init(spaceID: fixture.space, id: eurAccount.id), currency: .eur)
        let money = try Money("100", currency: .eur)
        let component = try EventComponent(metadata: base.metadata, purpose: .expense, amount: money)
        let movement = try AccountMovement(
            metadata: base.metadata, component: .init(spaceID: fixture.space, id: component.id), unit: eurUnit,
            amount: money.negated())
        let event = try LedgerEvent(
            metadata: base.metadata, dates: .init(financialDate: base.day),
            content: .init(components: [component], movements: [movement]))
        let bill = try SplitBill(
            metadata: base.metadata, name: "Euro bill", actual: .init(spaceID: fixture.space, id: component.id),
            total: money)
        let ref = ScopedReference(spaceID: fixture.space, id: bill.id)
        let owner = try BillParticipant(metadata: base.metadata, bill: ref, name: "Owner")
        let share = try BillShare(
            metadata: base.metadata, bill: ref,
            definition: .init(participant: .init(spaceID: fixture.space, id: owner.id), amount: money, personal: true))
        let context = try FinancialCalculationContext(basis: base.basis, cutoff: base.day, reportingCurrency: .usd)
        let ledger = try LedgerBook(
            spaceID: fixture.space, accounts: [base.account, eurAccount], units: [base.unit, eurUnit],
            openings: [base.opening], events: [event])
        let read = BillCalculationRead(
            source: try .init(context: context, ledger: ledger), bill: bill, parties: .init(participants: [owner]),
            shares: [share])
        let result = try LifeCalculationEngine.bill(read, currentReadBasis: base.basis)
        #expect(result.value == nil)
        #expect(result.gaps == ["bill-rate:EUR"])
    }

    @Test(arguments: ["personal share", "currency"])
    func settlementNeedsASharedShareInItsCurrency(_ invalid: String) throws {
        let fixture = try LifeReviewFixture()
        let parts = try fixture.parts()
        let receipt = try fixture.receipt("50")
        let source = try fixture.source([parts.event, receipt])
        let component = try #require(receipt.components.first)
        let settlement = try BillSettlement(
            metadata: fixture.base.metadata,
            share: .init(spaceID: fixture.space, id: invalid == "personal share" ? parts.personal.id : parts.shared.id),
            date: fixture.base.day, amount: Money("5", currency: invalid == "currency" ? .eur : .usd),
            kind: .received(.init(spaceID: fixture.space, id: component.id)))
        #expect(throws: DomainValidationError.invalidValue("bill settlement share")) {
            try LifeCalculationEngine.bill(
                fixture.read(parts, source: source, settlements: [settlement]), currentReadBasis: fixture.base.basis)
        }
    }

    // F470
    @Test func removedShareOfAnotherBillIsRejected() throws {
        let fixture = try LifeReviewFixture()
        let parts = try fixture.parts()
        let removed = try fixture.removedShare(of: .init(spaceID: fixture.space, id: EntityID<SplitBill>()))
        let read = fixture.read(
            parts, source: try fixture.source([parts.event]), shares: [parts.personal, parts.shared, removed])
        #expect(throws: DomainValidationError.missingReference("split bill")) {
            try LifeCalculationEngine.bill(read, currentReadBasis: fixture.base.basis)
        }
    }

    @Test func activeSettlementOfARemovedShareOfTheSameBillIsRejected() throws {
        let fixture = try LifeReviewFixture()
        let parts = try fixture.parts()
        let removed = try fixture.removedShare(of: .init(spaceID: fixture.space, id: parts.bill.id))
        let settlement = try BillSettlement(
            metadata: fixture.base.metadata, share: .init(spaceID: fixture.space, id: removed.id),
            date: fixture.base.day, amount: Money("5", currency: .usd), kind: .forgiven(reason: "Agreement"))
        let read = fixture.read(
            parts, source: try fixture.source([parts.event]), shares: [parts.personal, parts.shared, removed],
            settlements: [settlement])
        #expect(throws: DomainValidationError.invalidValue("bill settlement share")) {
            try LifeCalculationEngine.bill(read, currentReadBasis: fixture.base.basis)
        }
    }

    @Test func removedSettlementOfARemovedShareHasNoEffect() throws {
        let fixture = try LifeReviewFixture()
        let parts = try fixture.parts()
        let removed = try fixture.removedShare(of: .init(spaceID: fixture.space, id: parts.bill.id))
        let settlement = try BillSettlement(
            metadata: fixture.removedMetadata, share: .init(spaceID: fixture.space, id: removed.id),
            date: fixture.base.day, amount: Money("5", currency: .usd), kind: .forgiven(reason: "Agreement"))
        let read = fixture.read(
            parts, source: try fixture.source([parts.event]), shares: [parts.personal, parts.shared, removed],
            settlements: [settlement])
        let result = try LifeCalculationEngine.bill(read, currentReadBasis: fixture.base.basis)
        #expect(result.value?.receivable.value == (try ExactRational(ExactDecimal("40"))))
    }

    // F469
    @Test(arguments: [("60", "60", false), ("40", "60", true)])
    func twoBillsCannotOverClaimOneRepaymentComponent(_ first: String, _ second: String, _ valid: Bool) throws {
        let fixture = try LifeReviewFixture()
        let one = try fixture.parts(personal: "20", shared: "80")
        let two = try fixture.parts(personal: "20", shared: "80")
        let receipt = try fixture.receipt("100")
        let source = try fixture.source([one.event, two.event, receipt])
        let reads = try [
            fixture.read(
                one, source: source, settlements: [fixture.received(one.shared, first, actual: receipt)]),
            fixture.read(
                two, source: source, settlements: [fixture.received(two.shared, second, actual: receipt)]),
        ]
        for read in reads { _ = try LifeCalculationEngine.bill(read, currentReadBasis: fixture.base.basis) }
        if valid {
            try LifeCalculationEngine.validateBillPortfolio(reads, currentReadBasis: fixture.base.basis)
        } else {
            #expect(throws: DomainValidationError.outOfRange("bill actual coverage")) {
                try LifeCalculationEngine.validateBillPortfolio(reads, currentReadBasis: fixture.base.basis)
            }
        }
    }

    // G-life-1
    @Test(arguments: [("40", true), ("41", false)])
    func balancedLinkedReceiptIsAValidRepaymentActual(_ claim: String, _ valid: Bool) throws {
        let fixture = try LifeReviewFixture()
        let (positionAccount, position) = try fixture.positionUnit()
        let debt = try fixture.debt(principal: "41", liabilityAccount: position)
        let parts = try fixture.parts(personal: "59", shared: "41", debt: debt)
        let receipt = try fixture.balancedReceipt(position: "40", cash: "40", positionUnit: position)
        let source = try fixture.source([parts.event, receipt], extra: [(positionAccount, position)])
        let settlement = try fixture.received(parts.shared, claim, actual: receipt)
        let read = fixture.read(parts, source: source, debts: [debt], settlements: [settlement])
        if valid {
            let result = try LifeCalculationEngine.bill(read, currentReadBasis: fixture.base.basis)
            let row = try #require(result.value?.participants.first { !$0.personal })
            #expect(row.received.value == (try ExactRational(ExactDecimal("40"))))
        } else {
            #expect(throws: DomainValidationError.outOfRange("bill actual coverage")) {
                try LifeCalculationEngine.bill(read, currentReadBasis: fixture.base.basis)
            }
        }
    }

    @Test func unbalancedMixedReceiptIsRejected() throws {
        let fixture = try LifeReviewFixture()
        let (positionAccount, position) = try fixture.positionUnit()
        let debt = try fixture.debt(principal: "40", liabilityAccount: position)
        let parts = try fixture.parts(personal: "60", shared: "40", debt: debt)
        let receipt = try fixture.balancedReceipt(
            position: "40", cash: "30", component: "10", positionUnit: position)
        let source = try fixture.source([parts.event, receipt], extra: [(positionAccount, position)])
        let settlement = try fixture.received(parts.shared, "10", actual: receipt)
        #expect(throws: DomainValidationError.invalidValue("unbalanced debt settlement")) {
            try LifeCalculationEngine.bill(
                fixture.read(parts, source: source, debts: [debt], settlements: [settlement]),
                currentReadBasis: fixture.base.basis)
        }
    }

    // G-life-4
    @Test(arguments: ["no rate", "rate after the event"])
    func missingAcceptedRateIsNotACurrencyMismatch(_ case: String) throws {
        let fixture = try LifeReviewFixture()
        let (euroAccount, euro) = try fixture.eurUnit()
        let later = try FinancialDate(year: 2026, month: 10, day: 2)
        let rates = try `case` == "no rate" ? [] : [fixture.eurRate("1.25", on: later)]
        let parts = try fixture.parts()
        let receipt = try fixture.eurEvent(.debtPrincipal, "100", unit: euro, rates: rates)
        let source = try fixture.source([parts.event, receipt], extra: [(euroAccount, euro)])
        let settlement = try BillSettlement(
            metadata: fixture.base.metadata, share: .init(spaceID: fixture.space, id: parts.shared.id),
            date: fixture.base.day, amount: Money("10", currency: .usd),
            kind: .received(.init(spaceID: fixture.space, id: #require(receipt.components.first).id)))
        #expect(throws: DomainValidationError.missingReference("accepted conversion basis")) {
            try LifeCalculationEngine.bill(
                fixture.read(parts, source: source, settlements: [settlement]), currentReadBasis: fixture.base.basis)
        }
    }

    // F482
    @Test(arguments: [(["40.09"], true), (["40.10"], false), (["20.05", "20.04"], true)])
    func foreignClaimIsQuantizedToTheComponentMinorUnits(_ claims: [String], _ valid: Bool) throws {
        let fixture = try LifeReviewFixture()
        let (euroAccount, euro) = try fixture.eurUnit()
        let rate = try fixture.eurRate("1.25", on: fixture.base.day)
        let parts = try fixture.parts(personal: "20", shared: "80")
        let receipt = try fixture.eurEvent(.debtPrincipal, "32.07", unit: euro, rates: [rate])
        let source = try fixture.source([parts.event, receipt], extra: [(euroAccount, euro)])
        let settlements = try claims.map { try fixture.received(parts.shared, $0, actual: receipt) }
        let read = fixture.read(parts, source: source, settlements: settlements)
        if valid {
            let result = try LifeCalculationEngine.bill(read, currentReadBasis: fixture.base.basis)
            #expect(result.value != nil)
        } else {
            #expect(throws: DomainValidationError.outOfRange("bill actual coverage")) {
                try LifeCalculationEngine.bill(read, currentReadBasis: fixture.base.basis)
            }
        }
    }

    // F477
    @Test func participantRowsDoNotDependOnShareInputOrder() throws {
        let fixture = try LifeReviewFixture()
        let parts = try fixture.parts()
        let source = try fixture.source([parts.event])
        let forward = try LifeCalculationEngine.bill(
            fixture.read(parts, source: source, shares: [parts.personal, parts.shared]),
            currentReadBasis: fixture.base.basis)
        let reversed = try LifeCalculationEngine.bill(
            fixture.read(parts, source: source, shares: [parts.shared, parts.personal]),
            currentReadBasis: fixture.base.basis)
        let rows = try #require(forward.value).participants
        #expect(rows == (try #require(reversed.value).participants))
        let order = rows.map(\.participant.id.rawValue.uuidString)
        #expect(order == order.sorted())
    }

    // F468
    @Test func receivedAndForgivenTotalsCloseTheCostIdentity() throws {
        let fixture = try LifeReviewFixture()
        let parts = try fixture.parts()
        let receipt = try fixture.receipt("10")
        let source = try fixture.source([parts.event, receipt])
        let received = try fixture.received(parts.shared, "10", actual: receipt)
        let forgiven = try BillSettlement(
            metadata: fixture.base.metadata, share: .init(spaceID: fixture.space, id: parts.shared.id),
            date: fixture.base.day, amount: Money("10", currency: .usd), kind: .forgiven(reason: "Agreement"))
        let result = try LifeCalculationEngine.bill(
            fixture.read(parts, source: source, settlements: [received, forgiven]),
            currentReadBasis: fixture.base.basis)
        let value = try #require(result.value)
        #expect(value.personalCost.value == (try ExactRational(ExactDecimal("60"))))
        #expect(value.receivable.value == (try ExactRational(ExactDecimal("20"))))
        #expect(value.receivedTotal.value == (try ExactRational(ExactDecimal("10"))))
        #expect(value.forgivenTotal.value == (try ExactRational(ExactDecimal("10"))))
        let sum = try value.personalCost.adding(value.receivable).adding(value.receivedTotal)
            .adding(value.forgivenTotal)
        #expect(sum.value == (try ExactRational(ExactDecimal("100"))))
    }

    @Test func costIdentityHoldsAfterConversionToTheReportingCurrency() throws {
        let fixture = try LifeReviewFixture()
        let parts = try fixture.parts()
        let receipt = try fixture.receipt("10")
        let rate = try ExchangeRateBasis(
            pair: .init(source: .usd, destination: .eur), rate: ExactDecimal("0.5"),
            provenance: RateProvenance(source: "Synthetic", date: fixture.base.day))
        let context = try FinancialCalculationContext(
            basis: fixture.base.basis, cutoff: fixture.base.day, reportingCurrency: .eur, rates: [rate])
        let ledger = try LedgerBook(
            spaceID: fixture.space, accounts: [fixture.base.account], units: [fixture.base.unit],
            openings: [fixture.base.opening], events: [parts.event, receipt])
        let source = try FinancialLedgerRead(context: context, ledger: ledger)
        let received = try fixture.received(parts.shared, "10", actual: receipt)
        let forgiven = try BillSettlement(
            metadata: fixture.base.metadata, share: .init(spaceID: fixture.space, id: parts.shared.id),
            date: fixture.base.day, amount: Money("10", currency: .usd), kind: .forgiven(reason: "Agreement"))
        let result = try LifeCalculationEngine.bill(
            fixture.read(parts, source: source, settlements: [received, forgiven]),
            currentReadBasis: fixture.base.basis)
        let value = try #require(result.value)
        #expect(value.personalCost.value == (try ExactRational(ExactDecimal("30"))))
        #expect(value.receivable.value == (try ExactRational(ExactDecimal("10"))))
        #expect(value.receivedTotal.value == (try ExactRational(ExactDecimal("5"))))
        #expect(value.forgivenTotal.value == (try ExactRational(ExactDecimal("5"))))
    }

    // F481
    private func dispute(
        _ share: BillShare, _ amount: String, fixture: LifeReviewFixture, on date: FinancialDate? = nil
    ) throws -> BillSettlement {
        try BillSettlement(
            metadata: fixture.base.metadata, share: .init(spaceID: fixture.space, id: share.id),
            date: date ?? fixture.base.day, amount: Money(amount, currency: .usd), kind: .disputed)
    }

    @Test func laterPaymentSupersedesADisputeOfTheWholeShare() throws {
        let fixture = try LifeReviewFixture()
        let parts = try fixture.parts(total: "150", personal: "50", shared: "100")
        let receipt = try fixture.receipt("50")
        let source = try fixture.source([parts.event, receipt])
        let settlements = try [
            dispute(parts.shared, "100", fixture: fixture), fixture.received(parts.shared, "50", actual: receipt),
        ]
        let result = try LifeCalculationEngine.bill(
            fixture.read(parts, source: source, settlements: settlements), currentReadBasis: fixture.base.basis)
        let row = try #require(result.value?.participants.first { !$0.personal })
        #expect(row.outstanding.value == (try ExactRational(ExactDecimal("50"))))
        #expect(row.disputed.value == (try ExactRational(ExactDecimal("50"))))
    }

    @Test func disputesAboveTheShareAreRejected() throws {
        let fixture = try LifeReviewFixture()
        let parts = try fixture.parts(total: "150", personal: "50", shared: "100")
        let source = try fixture.source([parts.event])
        let settlements = try [
            dispute(parts.shared, "60", fixture: fixture), dispute(parts.shared, "60", fixture: fixture),
        ]
        #expect(throws: DomainValidationError.outOfRange("bill share dispute")) {
            try LifeCalculationEngine.bill(
                fixture.read(parts, source: source, settlements: settlements), currentReadBasis: fixture.base.basis)
        }
    }

    @Test func disputeAfterTheCutoffIsIgnored() throws {
        let fixture = try LifeReviewFixture()
        let parts = try fixture.parts(total: "150", personal: "50", shared: "100")
        let source = try fixture.source([parts.event])
        let later = try FinancialDate(year: 2026, month: 10, day: 10)
        let settlements = try [dispute(parts.shared, "100", fixture: fixture, on: later)]
        let result = try LifeCalculationEngine.bill(
            fixture.read(parts, source: source, settlements: settlements), currentReadBasis: fixture.base.basis)
        let row = try #require(result.value?.participants.first { !$0.personal })
        #expect(row.disputed.value == .zero)
        #expect(row.outstanding.value == (try ExactRational(ExactDecimal("100"))))
    }
}
