public import Foundation
public import VeyrandiCore

/// One Apple Maps result, without MapKit types.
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

/// The Location of a record. A record refers to a place, not to a name, so two places with one name stay apart.
public enum NativeRecordPlace {
    public static func canEdit(_ event: LedgerEvent) -> Bool {
        event.metadata.state.isActive && event.content.annotations.transferTopology == .local
            && !event.components.contains { $0.purpose == .transferPrincipal }
    }

    /// An empty name removes the location. `nil` means that nothing changes.
    public static func prepare(  // swiftlint:disable:this function_parameter_count
        name: String, saved: ScopedReference<Place>?, result: NativeRecordPlaceResult?,
        record: ScopedReference<LedgerEvent>, book: LedgerBook, deviceID: UUID, operationID: UUID, at instant: Date
    ) throws -> LedgerCommand? {
        try record.require(spaceID: book.spaceID)
        guard let event = book.events.first(where: { $0.id == record.id }), canEdit(event) else {
            throw DomainValidationError.conflict
        }
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let current = event.content.annotations.place
        let existing = try resolve(trimmed, saved: saved, result: result, current: current, book: book)
        var created: Place?
        if existing == nil, !trimmed.isEmpty {
            let chosen = result?.name == trimmed ? result : nil
            created = try Place(
                metadata: .init(spaceID: book.spaceID, createdAt: instant), name: trimmed, location: chosen?.location,
                address: chosen?.address)
        }
        let target = existing ?? created.map { .init(spaceID: book.spaceID, id: $0.id) }
        guard target != current else { return nil }
        let annotations = event.content.annotations
        let corrected = try NativeRecordCommand.event(event) {
            $0.with(
                annotations: .init(
                    note: annotations.note, conversionRates: annotations.conversionRates,
                    transferTopology: annotations.transferTopology,
                    excludedFromReports: annotations.excludedFromReports, place: target, settles: annotations.settles))
        }
        return try NativeRecordCommand.correcting(
            [corrected], adding: created.map { [.place($0)] } ?? [],
            intent: ["place", target?.id.rawValue.uuidString ?? ""], book: book, deviceID: deviceID,
            operationID: operationID, at: instant)
    }

    /// In order: the chosen saved place, the saved place of the chosen result, the current place when its name was
    /// retyped, and the one saved place with this name.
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
