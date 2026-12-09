import Foundation
import Testing
import VeyrandiCore

@Suite struct CardFundingBoundaryTests {
    @Test func laterInverseObservationCannotExpandHistoricalCardCoverage() throws {
        let fixture = try CardFundingFixture()
        let base = fixture.base
        let component = try EventComponent(
            metadata: base.metadata, purpose: .expense, amount: Money("40", currency: .eur))
        let reference = ScopedReference(spaceID: base.metadata.spaceID, id: component.id)
        let movement = try AccountMovement(
            metadata: base.metadata, component: reference, unit: fixture.cardUnit,
            amount: Money("-20", currency: .usd))
        let accepted = try ExchangeRateBasis(
            pair: .init(source: .eur, destination: .usd), rate: ExactDecimal("0.5"),
            provenance: .init(source: "Accepted card transaction", date: base.day))
        let later = try ExchangeRateBasis(
            pair: .init(source: .usd, destination: .eur), rate: ExactDecimal("1"),
            provenance: .init(source: "Later inverse observation", date: base.day.adding(days: 1)))
        let event = try LedgerEvent(
            metadata: base.metadata, dates: .init(financialDate: base.day, recordedAt: Date(timeIntervalSince1970: 0)),
            content: .init(
                components: [component], movements: [movement],
                annotations: .init(conversionRates: [accepted])))
        var records = fixture.read.funding.records
        records.events = [event]
        records.rates.append(later)
        records.balances[.init(spaceID: base.metadata.spaceID, id: fixture.cardUnit.id)] = .anchored(
            try Money("-20", currency: .usd))
        let read = CardFundingRead(
            funding: try .init(
                basis: base.basis, cutoff: base.day.adding(days: 2),
                reportingCurrency: .usd, records: records), bindings: fixture.read.bindings)
        let request = CardFundingRequest(
            binding: fixture.request.binding, allocation: fixture.request.allocation, actual: reference,
            adjustment: try .init(amount: Money("30", currency: .usd), action: .purchase))
        #expect(throws: DomainValidationError.outOfRange("card actual reserve coverage")) {
            try CardFundingEngine.accept(
                request, read: read, currentReadBasis: base.basis, at: Date(timeIntervalSince1970: 0))
        }
    }

    @Test(arguments: ["released", "destination", "protectedFlag"])
    func purchaseLinkMustMatchReviewedFundingUse(_ mismatch: String) throws {
        let fixture = try CardFundingFixture()
        let accepted = try CardFundingEngine.accept(
            fixture.request, read: fixture.read, currentReadBasis: fixture.base.basis,
            at: Date(timeIntervalSince1970: 0))
        let original = try #require(accepted.funding.records.uses.first)
        let destination = try #require(accepted.funding.records.reassignments.first)
        var records = accepted.funding.records
        var links = accepted.links
        if mismatch == "released" {
            let use = try FundingUse(
                id: original.id, metadata: original.metadata, allocation: original.allocation,
                money: original.money, kind: .released(confirmedProtectedRelease: false))
            records.uses = [use]
            records.reassignments = []
            records.allocations.removeAll { $0.id == destination.destination }
        } else if mismatch == "destination" {
            let allocation = try #require(records.allocations.first { $0.id == destination.destination })
            let source = try #require(records.allocations.first { $0.id == original.allocation.id })
            let use = try FundingUse(
                id: original.id, metadata: original.metadata, allocation: original.allocation,
                money: original.money, kind: .reassigned(source.target, confirmedProtectedRelease: false))
            records.uses = [use]
            records.allocations = try records.allocations.map { value in
                value.id == allocation.id
                    ? try FundingAllocation(
                        id: value.id, metadata: value.metadata,
                        target: source.target, assignment: value.assignment, period: value.period) : value
            }
        } else {
            let link = try #require(links.first)
            let request = CardFundingRequest(
                binding: fixture.request.binding, allocation: fixture.request.allocation,
                actual: fixture.request.actual,
                adjustment: try .init(
                    amount: fixture.request.adjustment.amount,
                    action: .purchase, confirmedProtectedRelease: true))
            links = [.init(id: link.id, metadata: link.metadata, request: request, use: original.id)]
        }
        let read = try cardBoundaryRead(accepted, records: records, links: links)
        #expect(throws: DomainValidationError.conflict) {
            try CardFundingEngine.summary(
                binding: fixture.request.binding, read: read, currentReadBasis: read.funding.basis)
        }
    }

    @Test(arguments: [false, true])
    func repaymentLinkCannotBeAReleaseOrAnotherActual(_ differentActual: Bool) throws {
        let fixture = try CardFundingFixture()
        let prepared = try cardBoundaryRepayment(fixture)
        let accepted = try CardFundingEngine.accept(
            prepared.1, read: prepared.0, currentReadBasis: prepared.0.funding.basis, at: Date(timeIntervalSince1970: 0)
        )
        let link = try #require(accepted.links.last)
        let original = try #require(accepted.funding.records.uses.first { $0.id == link.use })
        let kind: FundingUseKind =
            differentActual ? .consumed(fixture.request.actual) : .released(confirmedProtectedRelease: false)
        var records = accepted.funding.records
        records.uses = try records.uses.map { value in
            value.id == original.id
                ? try FundingUse(
                    id: value.id, metadata: value.metadata,
                    allocation: value.allocation, money: value.money, kind: kind) : value
        }
        let read = try cardBoundaryRead(accepted, records: records)
        #expect(throws: DomainValidationError.conflict) {
            try CardFundingEngine.summary(
                binding: fixture.request.binding, read: read, currentReadBasis: read.funding.basis)
        }
    }

    @Test(arguments: [false, true])
    func refundAndCreditReturnBackedReserve(_ credit: Bool) throws {
        let fixture = try CardFundingFixture()
        let accepted = try CardFundingEngine.accept(
            fixture.request, read: fixture.read, currentReadBasis: fixture.base.basis,
            at: Date(timeIntervalSince1970: 0))
        let allocation = try #require(accepted.funding.records.allocations.first { $0.target.id == fixture.reserve.id })
        let destination = try #require(accepted.funding.records.targets.first { $0.definition.purpose == .envelope })
        let component = try EventComponent(
            metadata: fixture.base.metadata,
            purpose: credit ? .reconciliation : .refund, amount: Money("40", currency: .usd))
        let ref = ScopedReference(spaceID: fixture.base.metadata.spaceID, id: component.id)
        let movement = try AccountMovement(
            metadata: fixture.base.metadata, component: ref,
            unit: fixture.cardUnit, amount: component.amount)
        let event = try LedgerEvent(
            metadata: fixture.base.metadata,
            dates: .init(financialDate: fixture.base.day, recordedAt: Date(timeIntervalSince1970: 0)),
            content: .init(components: [component], movements: [movement]))
        var records = accepted.funding.records
        records.events.append(event)
        records.balances[.init(spaceID: fixture.base.metadata.spaceID, id: fixture.cardUnit.id)] = .anchored(
            try Money("0", currency: .usd))
        let read = try cardBoundaryRead(accepted, records: records)
        let target = ScopedReference(spaceID: fixture.base.metadata.spaceID, id: destination.id)
        let request = CardFundingRequest(
            binding: fixture.request.binding,
            allocation: .init(spaceID: fixture.base.metadata.spaceID, id: allocation.id), actual: ref,
            adjustment: try .init(
                amount: component.amount, action: credit ? .credit(returnTo: target) : .refund(returnTo: target)))
        let result = try CardFundingEngine.accept(
            request, read: read, currentReadBasis: read.funding.basis, at: Date(timeIntervalSince1970: 0))
        let run = try FundingEngine.evaluate(read: result.funding, currentReadBasis: result.funding.basis)
        let summary = try CardFundingEngine.summary(
            binding: fixture.request.binding, read: result, currentReadBasis: result.funding.basis)
        #expect(run.assigned == (try Money("100", currency: .usd)))
        #expect(run.outstanding[allocation.id]?.isZero == true)
        #expect(summary.value?.reserve.value == .zero)
        #expect(result.funding.records.uses.last?.kind == .reassigned(target, confirmedProtectedRelease: false))
    }

    @Test(arguments: ["-80", "10", "unknown"])
    func signedCardSummaryKeepsDebtCreditAndUnknownDistinct(_ value: String) throws {
        let fixture = try CardFundingFixture()
        var records = fixture.read.funding.records
        records.allocations = []
        let card = ScopedReference(spaceID: fixture.base.metadata.spaceID, id: fixture.cardUnit.id)
        records.balances[card] = value == "unknown" ? .unavailableOpening : .anchored(try Money(value, currency: .usd))
        let read = try cardBoundaryRead(fixture.read, records: records)
        let summary = try CardFundingEngine.summary(
            binding: fixture.request.binding, read: read, currentReadBasis: read.funding.basis)
        if value == "unknown" {
            #expect(summary.value?.debt == nil)
            #expect(summary.value?.credit == nil)
            #expect(summary.value?.unreservedDebt == nil)
            #expect(summary.gaps.contains("card-balance"))
        } else {
            #expect(summary.value?.debt == (try Money(value == "-80" ? "80" : "0", currency: .usd)))
            #expect(summary.value?.credit == (try Money(value == "10" ? "10" : "0", currency: .usd)))
            #expect(
                summary.value?.unreservedDebt?.value == (try ExactRational(ExactDecimal(value == "-80" ? "80" : "0"))))
        }
    }

    @Test(arguments: ["none", "protected", "both"])
    func protectedAndMinimumReserveRequireTheirSeparateConfirmations(_ confirmation: String) throws {
        let fixture = try CardFundingFixture()
        var records = fixture.read.funding.records
        let original = try #require(records.allocations.first)
        let target = try #require(records.targets.first { $0.id == original.target.id })
        let replacement = try FundingTarget(
            id: target.id, metadata: target.metadata, name: target.name,
            definition: .init(purpose: .envelope, minimumReserve: Money("100", currency: .usd)))
        records.targets = records.targets.map { $0.id == target.id ? replacement : $0 }
        let protectedAllocation = try FundingAllocation(
            id: original.id, metadata: original.metadata, target: original.target,
            assignment: .init(money: original.assignment.money, source: original.assignment.source, protected: true))
        records.allocations = [protectedAllocation]
        let read = try cardBoundaryRead(fixture.read, records: records)
        let request = CardFundingRequest(
            binding: fixture.request.binding, allocation: fixture.request.allocation,
            actual: fixture.request.actual,
            adjustment: try .init(
                amount: fixture.request.adjustment.amount,
                action: .purchase, confirmedProtectedRelease: confirmation != "none",
                confirmedReserveReductions: confirmation == "both" ? [original.target] : []))
        if confirmation == "both" {
            let result = try CardFundingEngine.accept(
                request, read: read, currentReadBasis: read.funding.basis, at: Date(timeIntervalSince1970: 0))
            let summary = try CardFundingEngine.summary(
                binding: fixture.request.binding, read: result, currentReadBasis: result.funding.basis)
            #expect(summary.value?.reserve.value == (try ExactRational(ExactDecimal("40"))))
            #expect(result.funding.records.allocations.last?.assignment.protected == true)
        } else {
            #expect(
                throws: DomainValidationError.invalidState(
                    confirmation == "none"
                        ? "protected release requires confirmation" : "minimum reserve release requires confirmation")
            ) {
                try CardFundingEngine.accept(
                    request, read: read, currentReadBasis: read.funding.basis, at: Date(timeIntervalSince1970: 0))
            }
        }
    }

}

private func cardBoundaryRead(
    _ read: CardFundingRead, records: FundingRecords,
    links: [CardReserveLink]? = nil
) throws -> CardFundingRead {
    .init(
        funding: try .init(
            basis: read.funding.basis, cutoff: read.funding.cutoff,
            reportingCurrency: read.funding.reportingCurrency, records: records), bindings: read.bindings,
        links: links ?? read.links)
}

private func cardBoundaryRepayment(_ fixture: CardFundingFixture) throws -> (CardFundingRead, CardFundingRequest) {
    let base = fixture.base
    let accepted = try CardFundingEngine.accept(
        fixture.request, read: fixture.read, currentReadBasis: base.basis, at: Date(timeIntervalSince1970: 0))
    let allocation = try #require(accepted.funding.records.allocations.first { $0.target.id == fixture.reserve.id })
    let component = try EventComponent(
        metadata: base.metadata, purpose: .debtPrincipal, amount: Money("40", currency: .usd))
    let ref = ScopedReference(spaceID: base.metadata.spaceID, id: component.id)
    let outgoing = try AccountMovement(
        metadata: base.metadata, component: ref, unit: base.unit, amount: component.amount.negated())
    let incoming = try AccountMovement(
        metadata: base.metadata, component: ref, unit: fixture.cardUnit, amount: component.amount)
    let event = try LedgerEvent(
        metadata: base.metadata, dates: .init(financialDate: base.day, recordedAt: Date(timeIntervalSince1970: 0)),
        content: .init(components: [component], movements: [outgoing, incoming]))
    var records = accepted.funding.records
    records.events.append(event)
    records.balances[base.reference] = .anchored(try Money("960", currency: .usd))
    records.balances[.init(spaceID: base.metadata.spaceID, id: fixture.cardUnit.id)] = .anchored(
        try Money("0", currency: .usd))
    let read = try cardBoundaryRead(accepted, records: records)
    let request = CardFundingRequest(
        binding: fixture.request.binding,
        allocation: .init(spaceID: base.metadata.spaceID, id: allocation.id), actual: ref,
        adjustment: try .init(amount: component.amount, action: .repayment))
    return (read, request)
}
