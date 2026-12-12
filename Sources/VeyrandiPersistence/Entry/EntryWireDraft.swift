import Foundation
import VeyrandiApplication
import VeyrandiCore

struct EntryWirePrepared: Codable {
    let command: LedgerWireCommand
    let basis: LedgerWireCalculationBasis
    let units: [LedgerWireUnit]
    init(_ value: NativeEntryPrepared) {
        command = .init(value.command); basis = .init(value.basis)
        units = value.units.map(LedgerWireUnit.init)
    }
    func value() throws -> NativeEntryPrepared {
        let values = try units.map { try $0.value() }
        return try .init(command: command.value(units: unitMap(values)), basis: basis.value(), units: values)
    }
}

private func unitMap(_ values: [AccountUnit]) throws -> [UUID: AccountUnit] {
    guard Set(values.map(\.id)).count == values.count else { throw LedgerPersistenceError.invalidArchive }
    return Dictionary(uniqueKeysWithValues: values.map { ($0.id.rawValue, $0) })
}

enum EntryWireCategory: Codable {
    case unassigned, selected(LedgerWireReference)
    init(_ value: ScopedReference<VeyrandiCore.Category>?) {
        if let value { self = .selected(.init(value)) } else { self = .unassigned }
    }
    var reference: ScopedReference<VeyrandiCore.Category>? {
        switch self {
        case .unassigned: nil
        case .selected(let value): value.value()
        }
    }
}

struct EntryWirePlanPayment: Codable {
    let plan: UUID
    let stage: UUID
    let refundable: Bool

    init(_ value: NativeEntryPlanPayment) {
        plan = value.plan; stage = value.stage.rawValue; refundable = value.refundable
    }

    var value: NativeEntryPlanPayment { .init(plan: plan, stage: .init(stage), refundable: refundable) }
}

struct EntryWirePlaceChoice: Codable {
    let name: String
    let saved: LedgerWireReference?
    let resultName: String?
    let latitude: Double?
    let longitude: Double?
    let accuracyMeters: Double?
    let address: String?

    init(_ value: NativeRecordPlaceChoice) {
        name = value.name; saved = value.saved.map(LedgerWireReference.init)
        resultName = value.result?.name; address = value.result?.address
        latitude = value.result?.location?.latitude; longitude = value.result?.location?.longitude
        accuracyMeters = value.result?.location?.accuracyMeters
    }

    func value() throws -> NativeRecordPlaceChoice {
        guard (latitude == nil) == (longitude == nil), latitude != nil || accuracyMeters == nil,
            resultName != nil || (latitude == nil && address == nil)
        else { throw LedgerPersistenceError.invalidArchive }
        let location = try latitude.flatMap { latitude in
            try longitude.map { try GeoLocation(latitude: latitude, longitude: $0, accuracyMeters: accuracyMeters) }
        }
        return .init(
            name: name, saved: saved?.value(),
            result: resultName.map { .init(name: $0, location: location, address: address) })
    }
}

struct EntryWireDraft: Codable {
    struct Identity: Codable {
        let draft: UUID, operation: UUID, event: UUID, component: UUID, classification: UUID, fee: UUID
        let sourceMovement: UUID, destinationMovement: UUID, feeMovement: UUID
        init(_ value: NativeEntryDraft) {
            draft = value.id; operation = value.operationID; event = value.eventID.rawValue
            component = value.componentID.rawValue; classification = value.classificationID.rawValue
            fee = value.feeID.rawValue
            sourceMovement = value.sourceMovementID.rawValue; destinationMovement = value.destinationMovementID.rawValue
            feeMovement = value.feeMovementID.rawValue
        }
    }
    let format: String
    let identity: Identity
    let space: UUID
    let kind: String
    let locale: String
    let amount: String, received: String, fee: String, rate: String, note: String
    let source: LedgerWireReference?
    let destination: LedgerWireReference?
    let category: EntryWireCategory
    let counterparty: EntryWireCounterparty
    let tags: [LedgerWireReference]
    let excluded: Bool
    let ruleChoiceConfirmed: Bool
    let amountCurrency: EntryWireInputCurrency
    let destinationCurrency: EntryWireInputCurrency
    let foreignCurrency: EntryWireInputCurrency
    let namedTemplate: EntryWireTemplateSelection
    let date: LedgerWireDay
    let repeatedEvent: LedgerWireEvent?
    let original: LedgerWireEvent?
    let originalUnits: [LedgerWireUnit]
    let prepared: EntryWirePrepared?
    let overviewTripID: UUID?
    let planPayment: EntryWirePlanPayment?
    let place: EntryWirePlaceChoice?
    let captureSource: String?
    init(_ value: NativeEntryDraft) {
        format = "veyrandi-local-entry"; identity = .init(value); space = value.spaceID.rawValue
        kind = value.kind.rawValue
        locale = value.inputLocaleIdentifier
        amount = value.amountText; received = value.receivedText; fee = value.feeText; rate = value.rateText
        note = value.note
        source = value.source.map(LedgerWireReference.init)
        destination = value.destination.map(LedgerWireReference.init)
        category = .init(value.category)
        counterparty = .init(value.counterparty)
        tags = value.tags.sorted { $0.id.rawValue.uuidString < $1.id.rawValue.uuidString }.map(LedgerWireReference.init)
        excluded = value.excludedFromReports
        ruleChoiceConfirmed = value.ruleChoiceConfirmed
        amountCurrency = .init(value.amountCurrency)
        destinationCurrency = .init(value.destinationCurrency)
        foreignCurrency = .init(value.foreignCurrency)
        namedTemplate = .init(value.namedTemplate)
        date = .init(value.date); repeatedEvent = value.repeatedEvent.map(LedgerWireEvent.init)
        original = value.original.map(LedgerWireEvent.init)
        originalUnits = value.originalUnits.map(LedgerWireUnit.init)
        prepared = value.prepared.map(EntryWirePrepared.init)
        overviewTripID = value.overviewTripID
        planPayment = value.planPayment.map(EntryWirePlanPayment.init)
        place = value.place.map(EntryWirePlaceChoice.init)
        captureSource = value.captureSource?.rawValue
    }
    func value(spaceID: SpaceID) throws -> NativeEntryDraft {
        guard format == "veyrandi-local-entry", spaceID.rawValue == space, let kind = NativeEntryKind(rawValue: kind)
        else { throw LedgerPersistenceError.invalidArchive }
        let units = try originalUnits.map { try $0.value() }
        var draft = try NativeEntryDraft(
            id: identity.draft, spaceID: spaceID, kind: kind, inputLocaleIdentifier: locale, amountText: amount,
            receivedText: received,
            feeText: fee, rateText: rate, source: source?.value(), destination: destination?.value(),
            category: category.reference,
            date: date.value(),
            note: note, operationID: identity.operation, eventID: .init(identity.event),
            componentID: .init(identity.component), classificationID: .init(identity.classification),
            feeID: .init(identity.fee), sourceMovementID: .init(identity.sourceMovement),
            destinationMovementID: .init(identity.destinationMovement), feeMovementID: .init(identity.feeMovement),
            originalUnits: units, repeatedEvent: repeatedEvent?.value(units: unitMap(units)),
            original: original?.value(units: unitMap(units)), prepared: prepared?.value(),
            overviewTripID: overviewTripID, planPayment: planPayment?.value,
            counterparty: counterparty.reference, tags: Set(tags.map { $0.value() }),
            excludedFromReports: excluded, ruleChoiceConfirmed: ruleChoiceConfirmed,
            amountCurrency: amountCurrency.value(), destinationCurrency: destinationCurrency.value(),
            foreignCurrency: foreignCurrency.value(),
            namedTemplate: namedTemplate.value(), place: place?.value())
        if let captureSource {
            guard let source = NativeCaptureSource(rawValue: captureSource) else {
                throw LedgerPersistenceError.invalidArchive
            }
            draft.captureSource = source
        }
        return draft
    }
}
