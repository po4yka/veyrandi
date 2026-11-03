import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiApplication

@Suite("Business records: eligible sources, allocation input rules, and non-profit purposes")
struct NativeBusinessRecordsBehaviorTests {
    let fixture: NativePurchaseFixture

    init() throws { fixture = try NativePurchaseFixture() }

    @Test("Each business purpose allocates only its own component purposes")
    func purposeContract() {
        #expect(NativeBusinessRecords.purposes(for: .income) == [.income])
        #expect(NativeBusinessRecords.purposes(for: .reimbursement) == [.income, .refund])
        #expect(NativeBusinessRecords.purposes(for: .expense) == [.expense, .fee])
        #expect(NativeBusinessRecords.purposes(for: .assetPurchase) == [.expense, .assetPrincipal])
    }

    @Test("Sources are newest first, leave out later days and other currencies, and stop at the limit")
    func sourcesOrderAndLimit() throws {
        let (book, events) = try fixture.book([
            .init(amount: "40.00", day: try fixture.day(9, 26), purpose: .income),
            .init(amount: "15.00", day: try fixture.day(9, 27), category: fixture.shopping),
            .init(amount: "6.00", day: try fixture.day(9, 28), purpose: .refund),
            .init(amount: "90.00", day: try fixture.day(10, 5), purpose: .income),
        ])
        let today = try fixture.day(9, 30)
        let reimbursable = NativeBusinessRecords.sources(
            in: book, currency: .eur, purpose: .reimbursement, today: today)
        #expect(reimbursable.map(\.event.id) == [events[2], events[0]])
        #expect(reimbursable.map(\.component.amount) == [try fixture.money("6.00"), try fixture.money("40.00")])
        #expect(reimbursable.map(\.id) == reimbursable.map(\.component.id))
        let newest = NativeBusinessRecords.sources(
            in: book, currency: .eur, purpose: .reimbursement, today: today, limit: 1)
        #expect(newest.map(\.event.id) == [events[2]])
        #expect(
            NativeBusinessRecords.sources(in: book, currency: .eur, purpose: .expense, today: today).map(\.event.id)
                == [events[1]])
        #expect(NativeBusinessRecords.sources(in: book, currency: .usd, purpose: .income, today: today).isEmpty)
    }

    @Test("A zero or sub-cent amount, a foreign client, or another currency is rejected before the claim cap")
    func allocationInputRules() throws {
        let (book, events) = try fixture.book([.init(amount: "50.00", day: try fixture.day(9, 26), purpose: .income)])
        let income = try #require(book.events.first { $0.id == events[0] })
        let client = NativeBusinessClient(name: "Synthetic client")
        let business = NativeBusiness(name: "Studio", currency: .eur, clients: [client])
        func allocation(_ amount: Money, client: UUID? = nil) -> NativeBusinessAllocation {
            .init(
                event: income.id, component: income.components[0].id, client: client, purpose: .income, amount: amount)
        }
        #expect(throws: NativeBusinessRecords.AllocationError.amount) {
            try NativeBusinessRecords.check(
                allocation(try fixture.money("0")), business: business, in: .init(), book: book)
        }
        #expect(throws: NativeBusinessRecords.AllocationError.amount) {
            try NativeBusinessRecords.check(
                allocation(try fixture.money("0.001")), business: business, in: .init(), book: book)
        }
        #expect(throws: NativeBusinessRecords.AllocationError.chooseClient) {
            try NativeBusinessRecords.check(
                allocation(try fixture.money("10.00"), client: UUID()), business: business, in: .init(), book: book)
        }
        #expect(throws: NativeBusinessRecords.AllocationError.chooseRecord) {
            try NativeBusinessRecords.check(
                allocation(try Money("10.00", currency: .usd)), business: business, in: .init(), book: book)
        }
        try NativeBusinessRecords.check(
            allocation(try fixture.money("50.00"), client: client.id), business: business, in: .init(), book: book)
    }

    @Test("Asset purchases and reimbursements are rows and CSV lines but not income, expenses, or profit")
    func nonProfitPurposes() throws {
        let (book, events) = try fixture.book([
            .init(amount: "200.00", day: try fixture.day(9, 26), category: fixture.shopping),
            .init(amount: "25.00", day: try fixture.day(9, 27), purpose: .refund),
            .init(amount: "80.00", day: try fixture.day(9, 28), purpose: .income),
        ])
        let records = try events.map { id in try #require(book.events.first { $0.id == id }) }
        let asset = NativeBusinessAllocation(
            event: records[0].id, component: records[0].components[0].id, purpose: .assetPurchase,
            amount: try fixture.money("200.00"))
        let refund = NativeBusinessAllocation(
            event: records[1].id, component: records[1].components[0].id, purpose: .reimbursement,
            amount: try fixture.money("25.00"))
        let income = NativeBusinessAllocation(
            event: records[2].id, component: records[2].components[0].id, purpose: .income,
            amount: try fixture.money("80.00"))
        let business = NativeBusiness(name: "Studio", currency: .eur, allocations: [asset, refund, income])
        let life = NativeLifeBook(businesses: [business])
        let today = try fixture.day(9, 30)
        let summary = try #require(try NativeBusinessRecords.summary(business, in: life, book: book, today: today))
        #expect(summary.income == (try fixture.money("80.00")))
        #expect(summary.expenses == (try fixture.money("0")))
        #expect(summary.profit == (try fixture.money("80.00")))
        let text = try #require(
            String(
                data: NativeBusinessCSVEncoder.encode(business, in: life, book: book, today: today), encoding: .utf8))
        #expect(
            text == "\"Date\",\"Record\",\"Client\",\"Type\",\"Allocated EUR\",\"Classification\",\"Label\"\r\n"
                + "\"2026-09-26\",\"\",\"\",\"asset\",\"200\",\"unclassified\",\"\"\r\n"
                + "\"2026-09-27\",\"\",\"\",\"reimbursement\",\"25\",\"unclassified\",\"\"\r\n"
                + "\"2026-09-28\",\"\",\"\",\"income\",\"80\",\"unclassified\",\"\"\r\n")
    }

    @Test("Two clients with one identity show the first stored name in the CSV")
    func duplicateClientIdentityUsesFirstName() throws {
        let (book, events) = try fixture.book([.init(amount: "10.00", day: try fixture.day(9, 26), purpose: .income)])
        let income = try #require(book.events.first { $0.id == events[0] })
        let id = UUID()
        let paid = NativeBusinessAllocation(
            event: income.id, component: income.components[0].id, client: id, purpose: .income,
            amount: try fixture.money("10.00"))
        let business = NativeBusiness(
            name: "Studio", currency: .eur,
            clients: [.init(id: id, name: "First name"), .init(id: id, name: "Second name")], allocations: [paid])
        let text = try #require(
            String(
                data: NativeBusinessCSVEncoder.encode(
                    business, in: .init(businesses: [business]), book: book, today: try fixture.day(9, 30)),
                encoding: .utf8))
        #expect(text.hasSuffix("\"2026-09-26\",\"\",\"[text] First name\",\"income\",\"10\",\"unclassified\",\"\"\r\n"))
    }
}
