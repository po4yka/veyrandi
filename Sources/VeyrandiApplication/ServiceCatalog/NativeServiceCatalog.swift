public import Foundation
public import VeyrandiCore

public struct NativeServiceBrand: Hashable, Sendable, Identifiable {
    public let id: String
    public let name: String
    public let otherNames: [String]
    public let kind: SubscriptionKind
    public let cycle: NativeSubscriptionService.Cycle
    public let regions: [String]
    public let mark: String?

    public static func == (left: Self, right: Self) -> Bool { left.id == right.id }

    public func hash(into hasher: inout Hasher) { hasher.combine(id) }
}

public enum NativeServiceCatalog {
    public static let all: [NativeServiceBrand] = entries.map(\.brand)

    private static let commonWorldCount = 14
    private static let commonRegionCount = 10
    private static let entries: [Entry] = load()
    private static let byKey = Dictionary(
        grouping: entries.flatMap { entry in Set(entry.keys).map { ($0, entry) } }, by: \.0
    )
    .mapValues { $0.map(\.1) }
    private static let byID = Dictionary(all.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })

    private struct Entry: Sendable {
        let brand: NativeServiceBrand
        let keys: [String]
    }

    public static func brand(_ id: String) -> NativeServiceBrand? { byID[id] }

    public static func named(_ name: String) -> NativeServiceBrand? {
        let key = key(name)
        let found = byKey[key] ?? []
        let sameName = found.filter { $0.keys.first == key }
        let match = sameName.isEmpty ? found : sameName
        return match.count == 1 ? match.first?.brand : nil
    }

    public static func common(in region: Locale.Region?) -> [NativeServiceBrand] {
        let drawn = all.filter { $0.mark != nil }
        let local = drawn.filter { brand in region.map { brand.regions.contains($0.identifier) } ?? false }
        let world = drawn.filter(\.regions.isEmpty)
        let chosen = Set(world.prefix(commonWorldCount) + local.prefix(commonRegionCount))
        return drawn.filter(chosen.contains)
    }

    public static func search(_ query: String) -> [NativeServiceBrand] {
        let term = key(query)
        guard !term.isEmpty else { return [] }
        let ranked = entries.compactMap { entry -> (rank: Int, brand: NativeServiceBrand)? in
            let ranks = entry.keys.compactMap { rank($0, term) }
            return ranks.min().map { ($0, entry.brand) }
        }
        return (0...2).flatMap { rank in ranked.filter { $0.rank == rank }.map(\.brand) }
    }

    private static func rank(_ key: String, _ term: String) -> Int? {
        if key == term { return 0 }
        if key.hasPrefix(term) { return 1 }
        return key.contains(term) ? 2 : nil
    }

    private static func key(_ text: String) -> String {
        text.trimmingCharacters(in: .whitespacesAndNewlines).searchKey
    }

    private static func load() -> [Entry] {
        do {
            guard let url = Bundle.module.url(forResource: "SubscriptionServices", withExtension: "json") else {
                throw CocoaError(.fileNoSuchFile)
            }
            return try JSONDecoder().decode([Row].self, from: Data(contentsOf: url)).map { row in
                guard let kind = SubscriptionKind(rawValue: row.kind),
                    let cycle = NativeSubscriptionService.Cycle(rawValue: row.cycle)
                else { throw DomainValidationError.invalidValue("subscription service") }
                let brand = NativeServiceBrand(
                    id: row.id, name: row.name, otherNames: row.otherNames ?? [], kind: kind, cycle: cycle,
                    regions: row.regions ?? [], mark: row.mark)
                return Entry(brand: brand, keys: ([brand.name] + brand.otherNames).map(key))
            }
        } catch {
            NativeFailureLog.record("service catalog load", error)
            return []
        }
    }

    private struct Row: Decodable {
        let id: String
        let name: String
        let otherNames: [String]?
        let kind: String
        let cycle: String
        let regions: [String]?
        let mark: String?
    }
}
