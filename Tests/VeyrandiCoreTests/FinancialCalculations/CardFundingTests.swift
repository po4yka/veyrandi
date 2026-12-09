import Foundation
import Testing
import VeyrandiCore

@Suite struct CardFundingTests {
    @Test func fundedPurchaseReassignsExistingCashWithoutNewExpense() throws {
        let fixture = try CardFundingFixture()
        let base = fixture.base
        let read = fixture.read
        let request = fixture.request
        let reserve = fixture.reserve
        let accepted = try CardFundingEngine.accept(
            request, read: read, currentReadBasis: base.basis, at: Date(timeIntervalSince1970: 0))
        let run = try FundingEngine.evaluate(read: accepted.funding, currentReadBasis: accepted.funding.basis)
        #expect(accepted.links.count == 1)
        #expect(run.read.records.allocations.filter { $0.target.id == reserve.id }.count == 1)
        #expect(run.assigned == (try Money("100", currency: .usd)))
        #expect(accepted.funding.basis.storeGeneration != base.basis.storeGeneration)
    }
}

extension CardFundingTests {
    @Test func repaymentConsumesReserveWithoutAnotherExpense() throws {
        let fixture = try CardFundingFixture()
        let base = fixture.base
        let accepted = try CardFundingEngine.accept(
            fixture.request, read: fixture.read, currentReadBasis: base.basis, at: Date(timeIntervalSince1970: 0))
        let allocation = try #require(accepted.funding.records.allocations.first { $0.target.id == fixture.reserve.id })
        let component = try EventComponent(
            metadata: base.metadata, purpose: .debtPrincipal, amount: Money("40", currency: .usd))
        let ref = ScopedReference(spaceID: base.metadata.spaceID, id: component.id)
        let outgoing = try AccountMovement(
            metadata: base.metadata, component: ref, unit: base.unit, amount: Money("-40", currency: .usd))
        let incoming = try AccountMovement(
            metadata: base.metadata, component: ref, unit: fixture.cardUnit, amount: Money("40", currency: .usd))
        let event = try LedgerEvent(
            metadata: base.metadata, dates: .init(financialDate: base.day, recordedAt: base.metadata.createdAt),
            content: .init(components: [component], movements: [outgoing, incoming]))
        var records = accepted.funding.records
        records.events.append(event)
        records.balances[base.reference] = .anchored(try Money("960", currency: .usd))
        records.balances[.init(spaceID: base.metadata.spaceID, id: fixture.cardUnit.id)] = .anchored(
            Money(.zero, currency: .usd))
        let read = CardFundingRead(
            funding: try .init(
                basis: accepted.funding.basis, cutoff: base.day,
                reportingCurrency: .usd, records: records), bindings: accepted.bindings, links: accepted.links)
        let request = CardFundingRequest(
            binding: fixture.request.binding,
            allocation: .init(spaceID: base.metadata.spaceID, id: allocation.id), actual: ref,
            adjustment: try .init(amount: Money("40", currency: .usd), action: .repayment))
        let result = try CardFundingEngine.accept(
            request, read: read, currentReadBasis: read.funding.basis, at: Date(timeIntervalSince1970: 0))
        let run = try FundingEngine.evaluate(read: result.funding, currentReadBasis: result.funding.basis)
        #expect(run.outstanding[allocation.id]?.isZero == true)
        #expect(run.assigned == (try Money("60", currency: .usd)))
        #expect(!event.components.contains { $0.purpose == .expense })
    }
}

extension CardFundingTests {
    @Test func mixedCashAndCardPurchaseCannotReserveTheCashPortion() throws {
        let fixture = try CardFundingFixture()
        let base = fixture.base
        let component = try EventComponent(
            metadata: base.metadata, purpose: .expense, amount: Money("100", currency: .usd))
        let ref = ScopedReference(spaceID: base.metadata.spaceID, id: component.id)
        let card = try AccountMovement(
            metadata: base.metadata, component: ref, unit: fixture.cardUnit, amount: Money("-40", currency: .usd))
        let cash = try AccountMovement(
            metadata: base.metadata, component: ref, unit: base.unit, amount: Money("-60", currency: .usd))
        let event = try LedgerEvent(
            metadata: base.metadata, dates: .init(financialDate: base.day, recordedAt: Date(timeIntervalSince1970: 0)),
            content: .init(components: [component], movements: [card, cash]))
        var records = fixture.read.funding.records
        records.events = [event]
        let read = CardFundingRead(
            funding: try .init(
                basis: base.basis, cutoff: base.day,
                reportingCurrency: .usd, records: records), bindings: fixture.read.bindings)
        let request = CardFundingRequest(
            binding: fixture.request.binding, allocation: fixture.request.allocation,
            actual: ref, adjustment: try .init(amount: Money("60", currency: .usd), action: .purchase))
        #expect(throws: DomainValidationError.outOfRange("card actual reserve coverage")) {
            try CardFundingEngine.accept(
                request, read: read, currentReadBasis: base.basis, at: Date(timeIntervalSince1970: 0))
        }
    }
    @Test func staleAcceptanceAndRepeatedActualCoverageFail() throws {
        let fixture = try CardFundingFixture()
        let accepted = try CardFundingEngine.accept(
            fixture.request, read: fixture.read, currentReadBasis: fixture.base.basis,
            at: Date(timeIntervalSince1970: 0))
        #expect(throws: DomainValidationError.conflict) {
            try CardFundingEngine.accept(
                fixture.request, read: accepted, currentReadBasis: fixture.base.basis,
                at: Date(timeIntervalSince1970: 0))
        }
        #expect(throws: DomainValidationError.outOfRange("card actual reserve coverage")) {
            try CardFundingEngine.accept(
                fixture.request, read: accepted, currentReadBasis: accepted.funding.basis,
                at: Date(timeIntervalSince1970: 0))
        }
    }
}

extension CardFundingTests {
    @Test func foreignCashPaymentUsesAcceptedRateAndSeparatePrincipalParts() throws {
        let fixture = try CardFundingFixture()
        let base = fixture.base
        let euro = try AccountUnit(
            metadata: base.metadata, account: .init(spaceID: base.metadata.spaceID, id: base.account.id), currency: .eur
        )
        let paid = try EventComponent(
            metadata: base.metadata, purpose: .debtPrincipal, amount: Money("32", currency: .eur))
        let received = try EventComponent(
            metadata: base.metadata, purpose: .debtPrincipal, amount: Money("40", currency: .usd))
        let ref = ScopedReference(spaceID: base.metadata.spaceID, id: paid.id)
        let outgoing = try AccountMovement(
            metadata: base.metadata, component: ref, unit: euro, amount: Money("-32", currency: .eur))
        let incoming = try AccountMovement(
            metadata: base.metadata,
            component: .init(spaceID: base.metadata.spaceID, id: received.id), unit: fixture.cardUnit,
            amount: Money("40", currency: .usd))
        let rate = try ExchangeRateBasis(
            pair: .init(source: .eur, destination: .usd), rate: ExactDecimal("1.25"),
            provenance: .init(source: "Accepted synthetic conversion", date: base.day))
        let event = try LedgerEvent(
            metadata: base.metadata, dates: .init(financialDate: base.day, recordedAt: Date(timeIntervalSince1970: 0)),
            content: .init(
                components: [paid, received], movements: [outgoing, incoming],
                annotations: .init(conversionRates: [rate])))
        let allocation = try FundingAllocation(
            metadata: base.metadata, target: fixture.read.bindings[0].target,
            assignment: .init(money: Money("40", currency: .usd), source: .pool))
        var records = fixture.read.funding.records
        records.allocations = [allocation]; records.events = [event]
        records.rates = [try ExchangeRateBasis(pair: rate.pair, rate: ExactDecimal("1.0"), provenance: rate.provenance)]
        records.units.append(euro)
        records.balances[.init(spaceID: base.metadata.spaceID, id: euro.id)] = .anchored(
            try Money("100", currency: .eur))
        let read = CardFundingRead(
            funding: try .init(basis: base.basis, cutoff: base.day, reportingCurrency: .usd, records: records),
            bindings: fixture.read.bindings)
        let request = CardFundingRequest(
            binding: fixture.request.binding,
            allocation: .init(spaceID: base.metadata.spaceID, id: allocation.id), actual: ref,
            adjustment: try .init(amount: Money("40", currency: .usd), action: .repayment))
        let accepted = try CardFundingEngine.accept(
            request, read: read, currentReadBasis: base.basis, at: Date(timeIntervalSince1970: 0))
        let run = try FundingEngine.evaluate(read: accepted.funding, currentReadBasis: accepted.funding.basis)
        #expect(run.outstanding[allocation.id]?.isZero == true)
        #expect(run.read.records.consumptionRates.count == 1)
    }
}

extension CardFundingTests {
    @Test func foreignReserveUsesReportingRateForTheView() throws {
        let fixture = try CardFundingFixture()
        let base = fixture.base
        let allocation = try FundingAllocation(
            metadata: base.metadata, target: fixture.read.bindings[0].target,
            assignment: .init(money: Money("40", currency: .eur), source: .pool))
        let rate = try ExchangeRateBasis(
            pair: .init(source: .eur, destination: .usd), rate: ExactDecimal("1.25"),
            provenance: .init(source: "Synthetic view conversion", date: base.day))
        var records = fixture.read.funding.records
        records.allocations = [allocation]; records.rates = [rate]
        let read = CardFundingRead(
            funding: try .init(basis: base.basis, cutoff: base.day, reportingCurrency: .usd, records: records),
            bindings: fixture.read.bindings)
        let result = try CardFundingEngine.summary(
            binding: fixture.request.binding, read: read, currentReadBasis: base.basis)
        #expect(result.value?.reserve.value == (try ExactRational(ExactDecimal("50"))))
        #expect(result.value?.read == read)
        #expect(result.context.inputs.contains { $0.reference.rawValue == allocation.id.rawValue })
    }
}
