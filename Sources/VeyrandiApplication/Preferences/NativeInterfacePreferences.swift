public import Foundation
public import VeyrandiCore

public enum NativeInterfaceLanguage: String, CaseIterable, Hashable, Sendable {
    case system, english, russian
}

/// Person-owned display choices. The region does not select a currency, source permission or timezone.
public struct NativeInterfacePreferences: Hashable, Sendable {
    public let language: NativeInterfaceLanguage
    public let regionCode: String?
    public let revision: Revision

    public init(
        language: NativeInterfaceLanguage = .system, regionCode: String? = nil, revision: Revision = .initial
    ) throws {
        let normalized = regionCode?.trimmingCharacters(in: .whitespacesAndNewlines)
        if let normalized {
            guard normalized.utf8.count == 2,
                normalized.utf8.allSatisfy({ (65...90).contains($0) || (97...122).contains($0) }),
                Self.supportedRegionCodes.contains(normalized.uppercased())
            else { throw DomainValidationError.invalidState("unsupported display region") }
        }
        self.language = language
        self.regionCode = normalized?.uppercased()
        self.revision = revision
    }

    public static let supportedRegionCodes = Locale.Region.isoRegions(ofCategory: .territory)
        .map(\.identifier).filter { $0.utf8.count == 2 }.sorted()

    /// An interface choice changes formatting; billing calendars and display timezone keep their current ownership.
    public func displayLocale(overriding system: Locale) -> Locale {
        guard language != .system || regionCode != nil else { return system }
        var components = Locale.Components(identifier: system.identifier)
        components.region = regionCode.map { Locale.Region($0) } ?? system.region
        components.calendar = system.calendar.identifier
        components.timeZone = system.timeZone
        switch language {
        case .system: break
        case .english: components.languageComponents = Locale.Language.Components(languageCode: "en")
        case .russian: components.languageComponents = Locale.Language.Components(languageCode: "ru")
        }
        return Locale(components: components)
    }
}

public protocol NativeInterfaceStore: Sendable {
    func read() async throws -> NativeInterfacePreferences
    func save(_ value: NativeInterfacePreferences, expectedRevision: Revision) async throws
        -> NativeInterfacePreferences
}
