import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativePlanEstimateTests {
    private let start = Date(timeIntervalSince1970: 1_790_000_000)
    private func eur(_ text: String) throws -> Money { try Money(text, currency: .eur) }
    private func day(_ value: Int) throws -> FinancialDate { try FinancialDate(year: 2026, month: 11, day: value) }

    private func laptop() throws -> NativePlan {
        NativePlan(
            name: "Laptop", kind: .purchase, status: .active, estimate: try eur("1600.00"), wishlist: .wanted,
            createdAt: start, updatedAt: start)
    }

    @Test func aRevisionKeepsTheEarlierEstimateTheReasonAndTheSignedChange() throws {
        let quote = NativePlanQuote(
            source: "Shop quote", observed: try day(10), validUntil: try day(20), low: try eur("1500.00"),
            high: try eur("1900.00"), confidence: .medium)
        let revised = try NativePlanEstimates.revise(
            try laptop(), estimate: try eur("1750.00"), quote: quote, reason: "Price went up",
            at: start.addingTimeInterval(60))
        #expect(revised.estimate == (try eur("1750.00")))
        #expect(revised.revisions.count == 1)
        #expect(revised.revisions[0].previous == (try eur("1600.00")))
        #expect(revised.revisions[0].change == (try eur("150.00")))
        #expect(revised.revisions[0].reason == "Price went up")
        #expect(revised.quote.expired(on: try day(20)) == false)
        #expect(revised.quote.expired(on: try day(21)))
    }

    @Test func aQuoteOnlyChangeAddsNoRevisionAndNoChangeIsRefused() throws {
        let plan = try laptop()
        let quoted = try NativePlanEstimates.revise(
            plan, estimate: plan.estimate, quote: .init(source: "Site", confidence: .high), reason: nil, at: start)
        #expect(quoted.revisions.isEmpty)
        #expect(quoted.quote.source == "Site")
        #expect(throws: DomainValidationError.self) {
            try NativePlanEstimates.revise(
                quoted, estimate: quoted.estimate, quote: quoted.quote, reason: nil, at: start)
        }
    }

    @Test func aRangeOutOfOrderOrQuoteDatesBackwardsAreRefused() throws {
        #expect(throws: DomainValidationError.self) {
            try NativePlanEstimates.revise(
                try laptop(), estimate: try eur("1600.00"), quote: .init(low: try eur("1700.00")), reason: nil,
                at: start)
        }
        #expect(throws: DomainValidationError.self) {
            try NativePlanEstimates.revise(
                try laptop(), estimate: try eur("1600.00"),
                quote: .init(observed: try day(10), validUntil: try day(9)), reason: nil, at: start)
        }
    }

    @Test func thePurchaseTotalCountsFeesOnlyWhenTheyAreNotIncluded() throws {
        var purchase = NativePlanPurchase(quantity: 2, price: try eur("100.00"), fees: try eur("20.00"))
        #expect(try purchase.total() == (try eur("220.00")))
        purchase.feesIncluded = true
        #expect(try purchase.total() == (try eur("200.00")))
        #expect(try NativePlanPurchase(quantity: 2).total() == nil)
    }

    @Test func thePurchaseCostsReadBackIntoTheFormAndKeepTheirIdentities() throws {
        let purchase = NativePlanPurchase(
            quantity: 2, price: try eur("100.00"), fees: try eur("20.00"), feesIncluded: true)
        let costs = try purchase.costs(name: "Chair")
        var plan = try laptop()
        plan.estimate = nil
        plan.costs = costs
        #expect(NativePlanPurchase(reading: plan) == purchase)
        let edited = try NativePlanPurchase(quantity: 3).costs(name: "Chair", keeping: costs)
        #expect(edited.count == 1)
        #expect(edited[0].id == costs[0].id)
        #expect(edited[0].price == nil)
        #expect(throws: DomainValidationError.self) { try NativePlanPurchase(quantity: 0).costs(name: "Chair") }
    }

    @Test func aDuplicateHasNewIdentitiesAndNoPaymentsFundingOrRevisions() throws {
        var plan = try laptop()
        plan.costs = [.init(name: "Laptop", price: try eur("1600.00"))]
        plan.stages = [.init(name: "Deposit", kind: .deposit, amount: try eur("100.00"))]
        plan.payments = [
            .init(
                event: .init(), component: .init(), amount: try eur("100.00"), stage: plan.stages[0].id,
                role: .payment)
        ]
        plan.revisions = [.init(previous: nil, revised: try eur("1600.00"), reason: nil, at: start)]
        plan.priority = .high
        let copy = try NativePlanTemplates.duplicate(plan, name: "Copy of Laptop", at: start)
        #expect(copy.id != plan.id && copy.fundingTarget != plan.fundingTarget)
        #expect(copy.costs[0].id != plan.costs[0].id && copy.stages[0].id != plan.stages[0].id)
        #expect(copy.costs[0].price == plan.costs[0].price && copy.priority == .high)
        #expect(copy.payments.isEmpty && copy.revisions.isEmpty && copy.scenarios.isEmpty)
        #expect(copy.history.map(\.reason) == ["Copied from Laptop"])
        #expect(copy.status == .active)
        plan.status = .draft
        #expect(try NativePlanTemplates.duplicate(plan, name: "Copy", at: start).status == .draft)
    }

    @Test func aTemplateKeepsTheStructureRefusesATakenNameAndStartsANewPlan() throws {
        var plan = try laptop()
        plan.targetDate = try day(30)
        plan.costs = [.init(name: "Laptop", quantity: 2, price: try eur("800.00"))]
        var book = NativeLifeBook(plans: [plan])
        try NativePlanTemplates.save(plan, name: "Work laptop", in: &book)
        #expect(throws: NativePlanTemplates.Failure.nameTaken) {
            try NativePlanTemplates.save(plan, name: "work LAPTOP", in: &book)
        }
        let template = try #require(book.planTemplates.first)
        #expect(template.costs[0].quantity == 2 && template.costs[0].id != plan.costs[0].id)
        let started = try NativePlanTemplates.plan(from: template, at: start)
        #expect(started.name == "Work laptop" && started.targetDate == nil && started.status == .active)
        #expect(started.costs[0].id != template.costs[0].id)
    }

    @Test func replacingATemplateRebuildsTheEntryIncludingUnknownPricesAndFees() throws {
        let priced = NativePlanTemplate(name: "Trip", kind: .other, estimate: try eur("100"))
        let repair = NativePlanTemplate(
            name: "Repair", kind: .repair,
            costs: [.init(name: "Parts", price: nil), .init(name: "Labour", price: try eur("40"))])
        let delivery = try Money("5", currency: .usd)
        let purchase = NativePlanTemplate(
            name: "Desk", kind: .purchase,
            costs: try NativePlanPurchase(quantity: 2, fees: delivery).costs(name: "Desk"))
        var entry = NativePlanEntry(try NativePlanTemplates.plan(from: priced, at: start))
        #expect(try entry.amount == eur("100"))
        entry = NativePlanEntry(try NativePlanTemplates.plan(from: repair, at: start))
        #expect(entry.amount == nil)
        #expect(entry.plan?.kind == .repair)
        #expect(entry.plan?.costs.map(\.name) == ["Parts", "Labour"])
        #expect(entry.plan?.costs.first?.id != repair.costs.first?.id)
        entry = NativePlanEntry(try NativePlanTemplates.plan(from: purchase, at: start))
        #expect(entry.amount == nil)
        #expect(entry.purchase?.quantity == 2)
        #expect(entry.currency == .usd)
        #expect(entry.purchase?.fees == delivery)
    }

    @Test func aDuplicateKeepsTheSelectedOptionAndTheFormKeepsFeesAndTheItem() throws {
        var plan = try laptop()
        plan.estimate = nil
        plan.options = [
            .init(name: "A", costs: [.init(name: "A", price: try eur("10.00"))]),
            .init(name: "B", costs: [.init(name: "B", price: try eur("20.00"))]),
        ]
        plan.selectedOption = plan.options[1].id
        let copy = try NativePlanTemplates.duplicate(plan, name: "Copy", at: start)
        #expect(copy.selectedOption == copy.options[1].id)
        #expect(copy.selectedOption != plan.selectedOption)
        var item = NativePlanCost(name: "Desk", required: false, price: try eur("100.00"))
        item.quantity = 1
        let costs = try NativePlanPurchase(quantity: 2, price: nil, fees: try eur("15.00"))
            .costs(name: "Office", feeName: "Lieferung", keeping: [item])
        #expect(costs.map(\.name) == ["Desk", "Lieferung"])
        #expect(costs[0].required == false)
        #expect(costs[0].price == nil)
        #expect(costs[1].price == (try eur("15.00")))
    }
}
