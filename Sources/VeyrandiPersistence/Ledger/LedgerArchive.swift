public import Foundation
public import VeyrandiCore

public enum LedgerArchive {
    public static func encode(_ book: LedgerBook) throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        return try encoder.encode(LedgerWireBook(book))
    }

    public static func decode(_ data: Data, spaceID: SpaceID) throws -> LedgerBook {
        do {
            let wire = try JSONDecoder().decode(LedgerWireBook.self, from: data)
            guard wire.format == "veyrandi-local-ledger", wire.space == spaceID.rawValue else {
                throw LedgerPersistenceError.invalidArchive
            }
            return try wire.value()
        } catch let error as DomainValidationError {
            throw error
        } catch {
            throw LedgerPersistenceError.invalidArchive
        }
    }
}

struct LedgerWireBook: Codable {
    let format: String
    let space: UUID
    let generation: UInt64
    let purgedEvents: [UUID]
    let purgedOperations: [UUID]
    let accounts: [LedgerWireAccount]
    let units: [LedgerWireUnit]
    let openings: [LedgerWireOpening]
    let events: [LedgerWireEvent]
    let reconciliations: [LedgerWireReconciliation]
    let categories: [LedgerWireCategory]
    let tags: [LedgerWireTag]
    let places: [LedgerWirePlace]
    let rules: [LedgerWireRule]
    let templates: [LedgerWireTemplate]
    let counterparties: [LedgerWireCounterparty]
    let debts: [LedgerWireDebtPlan]
    let assets: [LedgerWireInvestmentAsset]
    let holdings: [LedgerWireInvestmentHolding]
    let noncash: [LedgerWireNoncashPosition]
    let capitalSnapshots: [LedgerWireCapitalSnapshot]
    let subscriptions: [LedgerWireSubscription]
    let repeatingPayments: [LedgerWireRepeatingPayment]
    let budgets: [LedgerWireBudget]
    let targets: [LedgerWireFundingTarget]
    let goals: [LedgerWireGoal]
    let allocations: [LedgerWireFundingAllocation]
    let uses: [LedgerWireFundingUse]
    let reassignments: [LedgerWireFundingReassignment]
    let importedReceipts: [LedgerWireImportedReceipt]
    let journal: [LedgerWireJournal]
    let trash: [LedgerWireTrash]
    let revisions: [LedgerWireRevision]
    init(_ value: LedgerBook) throws {
        format = "veyrandi-local-ledger"; space = value.spaceID.rawValue; generation = value.generation.rawValue
        purgedEvents = value.execution.purgedEventIDs.map(\.rawValue).sorted { $0.uuidString < $1.uuidString }
        purgedOperations = value.execution.purgedOperationIDs.sorted { $0.uuidString < $1.uuidString }
        accounts = value.accounts.map(LedgerWireAccount.init); units = value.units.map(LedgerWireUnit.init)
        openings = value.openings.map(LedgerWireOpening.init); events = value.events.map(LedgerWireEvent.init)
        reconciliations = value.reconciliations.map(LedgerWireReconciliation.init)
        categories = value.catalog.categories.map(LedgerWireCategory.init)
        tags = value.catalog.tags.map(LedgerWireTag.init)
        places = value.catalog.places.map(LedgerWirePlace.init)
        rules = value.catalog.rules.map(LedgerWireRule.init)
        templates = value.catalog.templates.map(LedgerWireTemplate.init)
        counterparties = value.catalog.counterparties.map(LedgerWireCounterparty.init)
        debts = value.capital.debts.map(LedgerWireDebtPlan.init)
        assets = value.capital.assets.map(LedgerWireInvestmentAsset.init)
        holdings = value.capital.holdings.map(LedgerWireInvestmentHolding.init)
        noncash = value.capital.noncash.map(LedgerWireNoncashPosition.init)
        capitalSnapshots = value.capital.snapshots.map(LedgerWireCapitalSnapshot.init)
        subscriptions = value.planning.subscriptions.map(LedgerWireSubscription.init)
        repeatingPayments = value.planning.repeatingPayments.map(LedgerWireRepeatingPayment.init)
        budgets = value.planning.budgets.map(LedgerWireBudget.init)
        targets = value.planning.targets.map(LedgerWireFundingTarget.init)
        goals = value.planning.goals.map(LedgerWireGoal.init)
        allocations = value.planning.allocations.map(LedgerWireFundingAllocation.init)
        uses = value.planning.uses.map(LedgerWireFundingUse.init)
        reassignments = value.planning.reassignments.map(LedgerWireFundingReassignment.init)
        importedReceipts = try value.execution.importedReceipts.map(LedgerWireImportedReceipt.init)
        journal = try value.journal.map(LedgerWireJournal.init); trash = value.trash.map(LedgerWireTrash.init)
        revisions = value.revisions.map(LedgerWireRevision.init)
    }
    func value() throws -> LedgerBook {
        let decodedUnits = try units.map { try $0.value() }
        guard Set(decodedUnits.map(\.id)).count == decodedUnits.count,
            Set(purgedEvents).count == purgedEvents.count, Set(purgedOperations).count == purgedOperations.count
        else {
            throw LedgerPersistenceError.invalidArchive
        }
        let lookup = Dictionary(uniqueKeysWithValues: decodedUnits.map { ($0.id.rawValue, $0) })
        return try .init(
            spaceID: .init(space), generation: .init(generation), accounts: accounts.map { try $0.value() },
            units: decodedUnits, openings: openings.map { try $0.value(units: lookup) },
            events: events.map { try $0.value(units: lookup) },
            reconciliations: reconciliations.map { try $0.value(units: lookup) },
            catalog: .init(
                categories: categories.map { try $0.value() }, counterparties: counterparties.map { try $0.value() },
                tags: tags.map { try $0.value() }, rules: rules.map { try $0.value() },
                templates: templates.map { try $0.value() }, places: places.map { try $0.value() }),
            planning: .init(
                budgets: budgets.map { try $0.value() }, targets: targets.map { try $0.value() },
                goals: goals.map { try $0.value() }, allocations: allocations.map { try $0.value() },
                uses: uses.map { try $0.value() }, subscriptions: subscriptions.map { try $0.value() },
                repeatingPayments: repeatingPayments.map { try $0.value() },
                reassignments: reassignments.map(\.value)),
            capital: .init(
                debts: debts.map { try $0.value() }, assets: assets.map { try $0.value() },
                holdings: holdings.map { try $0.value() }, noncash: noncash.map { try $0.value() },
                snapshots: capitalSnapshots.map { try $0.value() }),
            execution: .init(
                journal: journal.map { try $0.value(units: lookup) }, trash: trash.map { try $0.value(units: lookup) },
                revisions: revisions.map { try $0.value(units: lookup) },
                importedReceipts: importedReceipts.map { try $0.value() },
                purgedEventIDs: Set(purgedEvents.map(EntityID<LedgerEvent>.init)),
                purgedOperationIDs: Set(purgedOperations)))
    }
}
