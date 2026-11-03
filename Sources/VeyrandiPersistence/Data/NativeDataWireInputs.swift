import VeyrandiApplication
import VeyrandiCore

struct NativeDataWireInputs: Codable {
    let drafts: [EntryWireDraft]
    let analysis: [AnalysisWireRecord]
    let commandReviews: [NativeLedgerReviewWire]
    let planningDrafts: [PlanningWireDraft]
    let cancelledCommands: [NativeCancelledLedgerCommandWire]
    let overview: NativeOverviewWireState
    let purchases: PurchaseWireBook
    let life: LifeWireBook
    init(_ value: NativeDataRetainedInputs) {
        drafts = value.drafts.map(EntryWireDraft.init)
        analysis = value.analysis.map(AnalysisWireRecord.init)
        commandReviews = value.commandReviews.map(NativeLedgerReviewWire.init)
        planningDrafts = value.planningDrafts.map(PlanningWireDraft.init)
        cancelledCommands = value.cancelledCommands.map(NativeCancelledLedgerCommandWire.init)
        overview = .init(value.overview)
        purchases = .init(value.purchases)
        life = .init(value.life)
    }
    func value(spaceID: SpaceID) throws -> NativeDataRetainedInputs {
        try .init(
            drafts: drafts.map { try $0.value(spaceID: spaceID) },
            analysis: analysis.map { try $0.value() }, commandReviews: commandReviews.map { try $0.value() },
            planningDrafts: planningDrafts.map { try $0.value() },
            local: .init(
                cancelledCommands: cancelledCommands.map { try $0.value() }, overview: overview.value(),
                purchases: purchases.value(), life: life.value()))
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
