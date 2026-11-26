public import Foundation
public import VeyrandiCore

public struct NativeRecordPlaceResult: Hashable, Sendable {
    public let name: String
    public let location: GeoLocation?
    public let address: String?

    public init(name: String, location: GeoLocation?, address: String?) {
        self.name = name
        self.location = location
        self.address = address
    }
}

public struct NativeRecordPlaceChoice: Hashable, Sendable {
    public static let removed = NativeRecordPlaceChoice(name: "")

    public let name: String
    public let saved: ScopedReference<Place>?
    public let result: NativeRecordPlaceResult?

    public init(name: String, saved: ScopedReference<Place>? = nil, result: NativeRecordPlaceResult? = nil) {
        self.name = name
        self.saved = saved
        self.result = result
    }
}

public enum NativeRecordPlace {
    public static func canEdit(_ event: LedgerEvent) -> Bool {
        event.metadata.state.isActive && event.content.annotations.transferTopology == .local
            && !event.components.contains { $0.purpose == .transferPrincipal }
    }

    public static func prepare(  // swiftlint:disable:this function_parameter_count
        name: String, saved: ScopedReference<Place>?, result: NativeRecordPlaceResult?,
        record: ScopedReference<LedgerEvent>, book: LedgerBook, deviceID: UUID, operationID: UUID, at instant: Date
    ) throws -> LedgerCommand? {
        try record.require(spaceID: book.spaceID)
        guard let event = book.events.first(where: { $0.id == record.id }), canEdit(event) else {
            throw DomainValidationError.conflict
        }
        let current = event.content.annotations.place
        let (target, created) = try placement(
            .init(name: name, saved: saved, result: result), current: current, book: book, at: instant)
        guard target != current else { return nil }
        let annotations = event.content.annotations
        let corrected = try NativeRecordCommand.event(event) {
            $0.with(
                annotations: .init(
                    note: annotations.note, conversionRates: annotations.conversionRates,
                    transferTopology: annotations.transferTopology,
                    excludedFromReports: annotations.excludedFromReports, place: target, settles: annotations.settles,
                    refundLinks: annotations.refundLinks))
        }
        return try NativeRecordCommand.correcting(
            [corrected], adding: created.map { [.place($0)] } ?? [],
            intent: ["place", target?.id.rawValue.uuidString ?? ""], book: book, deviceID: deviceID,
            operationID: operationID, at: instant)
    }

    static func placement(
        _ choice: NativeRecordPlaceChoice, current: ScopedReference<Place>?, book: LedgerBook, at instant: Date
    ) throws -> (target: ScopedReference<Place>?, created: Place?) {
        let trimmed = choice.name.trimmingCharacters(in: .whitespacesAndNewlines)
        let existing = try resolve(trimmed, saved: choice.saved, result: choice.result, current: current, book: book)
        guard existing == nil, !trimmed.isEmpty else { return (existing, nil) }
        let chosen = choice.result?.name == trimmed ? choice.result : nil
        let created = try Place(
            metadata: .init(spaceID: book.spaceID, createdAt: instant), name: trimmed, location: chosen?.location,
            address: chosen?.address)
        return (.init(spaceID: book.spaceID, id: created.id), created)
    }

    private static func resolve(
        _ name: String, saved: ScopedReference<Place>?, result: NativeRecordPlaceResult?,
        current: ScopedReference<Place>?, book: LedgerBook
    ) throws -> ScopedReference<Place>? {
        guard !name.isEmpty else { return nil }
        let places = book.catalog.places
        func reference(_ place: Place) -> ScopedReference<Place> { .init(spaceID: book.spaceID, id: place.id) }
        if let saved {
            try saved.require(spaceID: book.spaceID)
            guard let place = places.first(where: { $0.id == saved.id }) else {
                throw DomainValidationError.missingReference("saved place")
            }
            if place.name == name { return saved }
        }
        if let result, result.name == name {
            return places.first { $0.name == name && $0.location == result.location }.map(reference)
        }
        if let current, places.contains(where: { $0.id == current.id && $0.name == name }) { return current }
        let same = places.filter { $0.name.localizedCaseInsensitiveCompare(name) == .orderedSame }
        return same.count == 1 ? same.first.map(reference) : nil
    }
}
