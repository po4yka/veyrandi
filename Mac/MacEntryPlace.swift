import Foundation
import MapKit
import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

struct MacEntryPlace: View {
    let book: LedgerBook
    let original: ScopedReference<Place>?
    @Binding var choice: NativeRecordPlaceChoice?
    @State private var request: Search?
    @State private var results = [NativeRecordPlaceResult]()
    @State private var message: LocalizedStringKey?

    private struct Search: Equatable {
        let id = UUID()
        let query: String
    }

    private var name: String {
        if let choice { return choice.name }
        return book.catalog.places.first { $0.id == original?.id }?.name ?? ""
    }

    private var query: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }

    private var saved: [Place] {
        book.catalog.places.filter { place in
            place.metadata.state.isActive
                && (query.isEmpty || place.name.localizedStandardContains(query)
                    || place.address?.localizedStandardContains(query) == true)
        }
    }

    var body: some View {
        HStack {
            TextField(
                "Place",
                text: Binding(
                    get: { name },
                    set: { select($0.isEmpty ? .removed : .init(name: $0)) })
            ).accessibilityIdentifier("entryPlace")
            if !saved.isEmpty {
                Menu("Saved places") {
                    ForEach(saved, id: \.id) { place in
                        Button {
                            select(.init(name: place.name, saved: .init(spaceID: book.spaceID, id: place.id)))
                        } label: {
                            Text(verbatim: [place.name, place.address].compactMap { $0 }.joined(separator: " · "))
                        }
                    }
                }.fixedSize()
            }
            if !name.isEmpty {
                Button("Remove place", systemImage: "xmark.circle") { select(.removed) }.labelStyle(.iconOnly)
            }
        }
        .task(id: request) {
            if let request { await search(request) }
        }
        if choice != nil && original != nil {
            Button("Keep original place") { select(nil) }
        }
        if !query.isEmpty {
            if let address = choice?.result?.address {
                Text(verbatim: address).foregroundStyle(.secondary)
            } else if choice?.saved == nil && choice?.result == nil && choice != nil {
                HStack {
                    Button("Search Apple Maps") {
                        message = nil
                        results = []
                        request = Search(query: query)
                    }.disabled(request != nil)
                    if request != nil {
                        ProgressView().controlSize(.small)
                        Button("Cancel search") { clear() }
                    } else {
                        Text("Search sends the place name to Apple Maps.").font(Font.allo(.footnote)).foregroundStyle(
                            .secondary)
                    }
                }
                if let message { Text(message).foregroundStyle(.secondary) }
                ForEach(results.indices, id: \.self) { index in
                    let item = results[index]
                    Button {
                        select(.init(name: item.name, result: item))
                    } label: {
                        VStack(alignment: .leading) {
                            Text(verbatim: item.name)
                            if let address = item.address { Text(verbatim: address).foregroundStyle(.secondary) }
                        }
                    }.buttonStyle(.plain)
                }
            }
        }
    }

    private func select(_ value: NativeRecordPlaceChoice?) {
        clear()
        choice = value
    }

    private func clear() {
        request = nil
        results = []
        message = nil
    }

    private func search(_ search: Search) async {
        let input = MKLocalSearch.Request()
        input.naturalLanguageQuery = search.query
        input.resultTypes = [.pointOfInterest, .address]
        do {
            let response = try await MKLocalSearch(request: input).start()
            guard !Task.isCancelled, search == request else { return }
            results = response.mapItems.prefix(6).compactMap { item in
                let coordinate = item.location.coordinate
                guard let location = GeoLocation.ifValid(latitude: coordinate.latitude, longitude: coordinate.longitude)
                else { return nil }
                return NativeRecordPlaceResult(
                    name: item.name ?? search.query, location: location, address: item.address?.fullAddress)
            }
            if results.isEmpty { message = "No places found" }
        } catch {
            guard !Task.isCancelled, search == request else { return }
            message = "Search is unavailable. You can save the name without a map position."
        }
        request = nil
    }
}
