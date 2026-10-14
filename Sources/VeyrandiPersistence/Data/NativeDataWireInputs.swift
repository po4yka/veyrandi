import VeyrandiApplication
import VeyrandiCore

struct NativeDataWireInputs: Codable {
    let drafts: [EntryWireDraft]
    let analysis: [AnalysisWireRecord]
    let commandReviews: [NativeLedgerReviewWire]
    let planningDrafts: [PlanningWireDraft]
    let cancelledCommands: [NativeCancelledLedgerCommandWire]
    init(_ value: NativeDataRetainedInputs) {
        drafts = value.drafts.map(EntryWireDraft.init)
        analysis = value.analysis.map(AnalysisWireRecord.init)
        commandReviews = value.commandReviews.map(NativeLedgerReviewWire.init)
        planningDrafts = value.planningDrafts.map(PlanningWireDraft.init)
        cancelledCommands = value.cancelledCommands.map(NativeCancelledLedgerCommandWire.init)
    }
    func value(spaceID: SpaceID) throws -> NativeDataRetainedInputs {
        try .init(
            drafts: drafts.map { try $0.value(spaceID: spaceID) },
            analysis: analysis.map { try $0.value() }, commandReviews: commandReviews.map { try $0.value() },
            planningDrafts: planningDrafts.map { try $0.value() },
            cancelledCommands: cancelledCommands.map { try $0.value() })
    }
}

struct NativeDataWireRead: Codable {
    let ledger: LedgerWireBook
    let basis: LedgerWireCalculationBasis
    init(_ value: FinancialEngineRead) throws {
        ledger = try .init(value.ledger)
        basis = .init(value.basis)
    }
    func value() throws -> FinancialEngineRead {
        try .init(ledger: ledger.value(), basis: basis.value())
    }
}
