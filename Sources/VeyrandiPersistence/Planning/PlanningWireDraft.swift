import Foundation
import VeyrandiApplication
import VeyrandiCore

enum PlanningWireStringChoice: Codable {
    case absent, value(String)
    init(_ value: String?) { self = value.map(Self.value) ?? .absent }
    var value: String? {
        switch self {
        case .absent: nil
        case .value(let value): value
        }
    }
}
enum PlanningWireContent: Codable {
    case budget(PlanningWireBudgetInput, String, String, [PlanningWireEnvelopeText])
    case cashBudget(PlanningWireCashInput, PlanningWireStringChoice, String)
    case goal(PlanningWireGoalInput, String, Bool, LedgerWireDay, String, String, Bool)
    case goalAssignment(PlanningWireGoalAssignment, String)
    case cashAssignment(PlanningWireCashAssignment, String)
    case cashUse(PlanningWireCashUse, String)
    case cashProposal(PlanningWireCashProposal)
    case cashMove(PlanningWireCashMove, String)
    init(_ value: NativePlanningDraftContent) {
        switch value {
        case .budget(let input, let limit, let cap, let envelopes):
            self = .budget(
                .init(input), limit, cap,
                envelopes.map { .init(rule: $0.key.rawValue, text: $0.value) }.sorted {
                    $0.rule.uuidString < $1.rule.uuidString
                })
        case .cashBudget(let input, let key, let name): self = .cashBudget(.init(input), .init(key), name)
        case .goal(let input, let amount, let enabled, let date, let extras):
            self = .goal(
                .init(input), amount, enabled, .init(date), extras.reserveText, extras.monthlyText,
                extras.monthlyEnabled)
        case .goalAssignment(let input, let amount): self = .goalAssignment(.init(input), amount)
        case .cashAssignment(let input, let amount): self = .cashAssignment(.init(input), amount)
        case .cashUse(let input, let amount): self = .cashUse(.init(input), amount)
        case .cashProposal(let input): self = .cashProposal(.init(input))
        case .cashMove(let input, let amount): self = .cashMove(.init(input), amount)
        }
    }
    func value(units: [UUID: AccountUnit]) throws -> NativePlanningDraftContent {
        switch self {
        case .budget(let input, let limit, let cap, let envelopes):
            try .budget(
                input.value(), limitText: limit, capText: cap, envelopeTexts: PlanningWireEnvelopeText.value(envelopes))
        case .cashBudget(let input, let key, let name):
            try .cashBudget(input.value(), categoryKey: key.value, categoryName: name)
        case .goal(let input, let amount, let enabled, let date, let reserve, let monthly, let monthlyEnabled):
            try .goal(
                input.value(), amountText: amount, deadlineEnabled: enabled, deadlineDate: date.value(),
                extras: .init(reserveText: reserve, monthlyText: monthly, monthlyEnabled: monthlyEnabled))
        case .goalAssignment(let input, let amount): try .goalAssignment(input.value(), amountText: amount)
        case .cashAssignment(let input, let amount): try .cashAssignment(input.value(), amountText: amount)
        case .cashUse(let input, let amount): try .cashUse(input.value(units: units), amountText: amount)
        case .cashProposal(let input): try .cashProposal(input.value())
        case .cashMove(let input, let amount): try .cashMove(input.value(), amountText: amount)
        }
    }
}
enum PlanningWirePrepared: Codable {
    case unprepared, reviewed(UUID, String)
    init(_ value: NativePlanningPreparedReference?) {
        self = value.map { .reviewed($0.operationID, $0.payloadDigest) } ?? .unprepared
    }
    func value() throws -> NativePlanningPreparedReference? {
        switch self {
        case .unprepared: nil
        case .reviewed(let operation, let digest): try .init(operationID: operation, payloadDigest: digest)
        }
    }
}
struct PlanningWireDraft: Codable {
    let format: String
    let id: UUID
    let basis: LedgerWireCalculationBasis
    let units: [LedgerWireUnit]
    let content: PlanningWireContent
    let locale: String
    let revision: UInt64
    let prepared: PlanningWirePrepared
    init(_ value: NativePlanningDraft) {
        format = "veyrandi-local-planning-inputs"; id = value.id; basis = .init(value.sourceBasis)
        units = value.units.map(LedgerWireUnit.init); content = .init(value.content)
        locale = value.inputLocaleIdentifier; revision = value.revision.rawValue
        prepared = .init(value.preparedReference)
    }
    func value() throws -> NativePlanningDraft {
        guard format == "veyrandi-local-planning-inputs", units.count <= 8192 else {
            throw LedgerPersistenceError.invalidArchive
        }
        let units = try units.map { try $0.value() }
        guard Set(units.map(\.id)).count == units.count else { throw LedgerPersistenceError.invalidArchive }
        let map = Dictionary(uniqueKeysWithValues: units.map { ($0.id.rawValue, $0) })
        return try .init(
            id: id, sourceBasis: basis.value(), units: units, content: content.value(units: map),
            inputLocaleIdentifier: locale, revision: .init(revision), preparedReference: prepared.value())
    }
}
