import Foundation
import VeyrandiApplication
import VeyrandiCore

struct LifeWirePlanCost: Codable {
    let id: UUID
    let name: String
    let kind: String
    let required: Bool
    let quantity: Int
    let price: PurchaseWireMoney?
    let includedInPrice: Bool
    let frequency: String

    init(_ value: NativePlanCost) {
        id = value.id.rawValue; name = value.name; kind = value.kind.rawValue; required = value.required
        quantity = value.quantity; price = value.price.map(PurchaseWireMoney.init)
        includedInPrice = value.includedInPrice; frequency = value.frequency.rawValue
    }

    func value() throws -> NativePlanCost {
        guard let kind = CostKind(rawValue: kind), let frequency = NativePlanCostFrequency(rawValue: frequency) else {
            throw LedgerPersistenceError.invalidArchive
        }
        return try .init(
            id: .init(id), name: name, kind: kind, required: required, quantity: quantity, price: price?.value(),
            includedInPrice: includedInPrice, frequency: frequency)
    }
}

struct LifeWirePlanStage: Codable {
    let id: UUID
    let name: String
    let kind: String
    let amount: PurchaseWireMoney
    let dueDate: LedgerWireDay?
    let refundable: Bool
    let bookingNote: String?

    init(_ value: NativePlanStage) {
        id = value.id.rawValue; name = value.name; kind = value.kind.rawValue; amount = .init(value.amount)
        dueDate = value.dueDate.map(LedgerWireDay.init); refundable = value.refundable; bookingNote = value.bookingNote
    }

    func value() throws -> NativePlanStage {
        guard let kind = NativePlanStageKind(rawValue: kind) else { throw LedgerPersistenceError.invalidArchive }
        return try .init(
            id: .init(id), name: name, kind: kind, amount: amount.value(), dueDate: dueDate?.value(),
            refundable: refundable, bookingNote: bookingNote)
    }
}

struct LifeWirePlanOption: Codable {
    let id: UUID
    let name: String
    let costs: [LifeWirePlanCost]

    init(_ value: NativePlanOption) {
        id = value.id.rawValue; name = value.name; costs = value.costs.map(LifeWirePlanCost.init)
    }

    func value() throws -> NativePlanOption {
        try .init(id: .init(id), name: name, costs: costs.map { try $0.value() })
    }
}

struct LifeWirePlanPayment: Codable {
    let id: UUID
    let event: UUID
    let component: UUID
    let amount: PurchaseWireMoney
    let stage: UUID?
    let role: String

    init(_ value: NativePlanPayment) {
        id = value.id.rawValue; event = value.event.rawValue; component = value.component.rawValue
        amount = .init(value.amount); stage = value.stage?.rawValue; role = value.role.rawValue
    }

    func value() throws -> NativePlanPayment {
        guard let role = NativePlanPaymentRole(rawValue: role) else { throw LedgerPersistenceError.invalidArchive }
        return try .init(
            id: .init(id), event: .init(event), component: .init(component), amount: amount.value(),
            stage: stage.map { .init($0) }, role: role)
    }
}

struct LifeWirePlanLifecycle: Codable {
    let status: String
    let reason: String?
    let changedAt: Date

    /// The stored key stays `at`.
    private enum CodingKeys: String, CodingKey {
        case status, reason
        case changedAt = "at"
    }

    init(_ value: NativePlanLifecycleEntry) {
        status = value.status.rawValue; reason = value.reason; changedAt = value.changedAt
    }

    func value() throws -> NativePlanLifecycleEntry {
        guard let status = NativePlanStatus(rawValue: status) else { throw LedgerPersistenceError.invalidArchive }
        return .init(status: status, reason: reason, at: changedAt)
    }
}

struct LifeWirePlanReceipt: Codable {
    let id: UUID
    let name: String
    let amount: PurchaseWireMoney
    let date: LedgerWireDay?

    init(_ value: NativePlanScenarioReceipt) {
        id = value.id.rawValue; name = value.name; amount = .init(value.amount)
        date = value.date.map(LedgerWireDay.init)
    }

    func value() throws -> NativePlanScenarioReceipt {
        try .init(id: .init(id), name: name, amount: amount.value(), date: date?.value())
    }
}

struct LifeWirePlanStageDate: Codable {
    let stage: UUID
    let date: LedgerWireDay
}

struct LifeWirePlanScenario: Codable {
    let id: UUID
    let name: String
    let horizonMonths: Int
    let floor: PurchaseWireMoney
    let stageDates: [LifeWirePlanStageDate]
    let option: UUID?
    let receipts: [LifeWirePlanReceipt]

    init(_ value: NativePlanScenario) {
        id = value.id.rawValue; name = value.name; horizonMonths = value.horizonMonths; floor = .init(value.floor)
        stageDates = value.stageDates.sorted { $0.key.rawValue.uuidString < $1.key.rawValue.uuidString }
            .map { .init(stage: $0.key.rawValue, date: .init($0.value)) }
        option = value.option?.rawValue; receipts = value.receipts.map(LifeWirePlanReceipt.init)
    }

    func value() throws -> NativePlanScenario {
        var dates: [EntityID<PaymentStage>: FinancialDate] = [:]
        for item in stageDates {
            // Two dates for one stage name no date; the record is damaged.
            guard dates.updateValue(try item.date.value(), forKey: .init(item.stage)) == nil else {
                throw LedgerPersistenceError.invalidArchive
            }
        }
        return try .init(
            id: .init(id), name: name, horizonMonths: horizonMonths, floor: floor.value(), stageDates: dates,
            option: option.map { .init($0) }, receipts: receipts.map { try $0.value() })
    }
}

/// The stored structure of one plan. The id sets are sorted so that one book always encodes to the same bytes.
struct LifeWirePlanStructure: Codable {
    let costs: [LifeWirePlanCost]
    let stages: [LifeWirePlanStage]
    let options: [LifeWirePlanOption]
    let selectedOption: UUID?
    let horizonMonths: Int
    let payments: [LifeWirePlanPayment]
    let fundingTarget: UUID
    let history: [LifeWirePlanLifecycle]
    let fulfilledCosts: [UUID]
    let waivedStages: [UUID]
    let scenarios: [LifeWirePlanScenario]
    let quote: LifeWirePlanQuote
    let revisions: [LifeWirePlanRevision]
    let priority: String

    init(_ value: NativePlan) {
        quote = .init(value.quote); revisions = value.revisions.map(LifeWirePlanRevision.init)
        priority = value.priority.rawValue
        costs = value.costs.map(LifeWirePlanCost.init); stages = value.stages.map(LifeWirePlanStage.init)
        options = value.options.map(LifeWirePlanOption.init); selectedOption = value.selectedOption?.rawValue
        horizonMonths = value.horizonMonths; payments = value.payments.map(LifeWirePlanPayment.init)
        fundingTarget = value.fundingTarget.rawValue; history = value.history.map(LifeWirePlanLifecycle.init)
        fulfilledCosts = value.fulfilledCosts.map(\.rawValue).sorted { $0.uuidString < $1.uuidString }
        waivedStages = value.waivedStages.map(\.rawValue).sorted { $0.uuidString < $1.uuidString }
        scenarios = value.scenarios.map(LifeWirePlanScenario.init)
    }
}

struct LifeWirePlanQuote: Codable {
    let source: String?
    let observed: LedgerWireDay?
    let validUntil: LedgerWireDay?
    let low: PurchaseWireMoney?
    let high: PurchaseWireMoney?
    let confidence: String?

    init(_ value: NativePlanQuote) {
        source = value.source; observed = value.observed.map(LedgerWireDay.init)
        validUntil = value.validUntil.map(LedgerWireDay.init); low = value.low.map(PurchaseWireMoney.init)
        high = value.high.map(PurchaseWireMoney.init); confidence = value.confidence?.rawValue
    }

    func value() throws -> NativePlanQuote {
        let level = try confidence.map { text in
            guard let level = NativePlanConfidence(rawValue: text) else { throw LedgerPersistenceError.invalidArchive }
            return level
        }
        return try .init(
            source: source, observed: observed?.value(), validUntil: validUntil?.value(), low: low?.value(),
            high: high?.value(), confidence: level)
    }
}

struct LifeWirePlanRevision: Codable {
    let previous: PurchaseWireMoney?
    let revised: PurchaseWireMoney?
    let reason: String?
    let changedAt: Date

    init(_ value: NativePlanEstimateRevision) {
        previous = value.previous.map(PurchaseWireMoney.init); revised = value.revised.map(PurchaseWireMoney.init)
        reason = value.reason; changedAt = value.changedAt
    }

    func value() throws -> NativePlanEstimateRevision {
        try .init(previous: previous?.value(), revised: revised?.value(), reason: reason, at: changedAt)
    }
}

struct LifeWirePlanTemplate: Codable {
    let id: UUID
    let name: String
    let kind: String
    let category: UUID?
    let estimate: PurchaseWireMoney?
    let costs: [LifeWirePlanCost]
    let priority: String
    let note: String?

    init(_ value: NativePlanTemplate) {
        id = value.id; name = value.name; kind = value.kind.rawValue; category = value.category?.rawValue
        estimate = value.estimate.map(PurchaseWireMoney.init); costs = value.costs.map(LifeWirePlanCost.init)
        priority = value.priority.rawValue; note = value.note
    }

    func value() throws -> NativePlanTemplate {
        guard let kind = PlanKind(rawValue: kind), let priority = NativePlanPriority(rawValue: priority) else {
            throw LedgerPersistenceError.invalidArchive
        }
        return try .init(
            id: id, name: name, kind: kind, category: category.map { .init($0) }, estimate: estimate?.value(),
            costs: costs.map { try $0.value() }, priority: priority, note: note)
    }
}
