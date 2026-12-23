public import Foundation
public import VeyrandiCore

public enum NativeWeekStart: String, CaseIterable, Hashable, Sendable {
    case system, monday, sunday
}

public struct NativeInterfacePreferences: Hashable, Sendable {
    public let language: AppLanguage?
    public let regionCode: String?
    public let weekStart: NativeWeekStart
    public let revision: Revision

    public init(
        language: AppLanguage? = nil, regionCode: String? = nil, weekStart: NativeWeekStart = .system,
        revision: Revision = .initial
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
        self.weekStart = weekStart
        self.revision = revision
    }

    public static let supportedRegionCodes = Locale.Region.isoRegions(ofCategory: .territory)
        .map(\.identifier).filter { $0.utf8.count == 2 }.sorted()

    public func displayLocale(overriding device: Locale) -> Locale {
        let system = device.withFinancialMonths
        guard language != nil || regionCode != nil || weekStart != .system else { return system }
        var components = Locale.Components(identifier: system.identifier)
        components.region = regionCode.map { Locale.Region($0) } ?? system.region
        components.calendar = system.calendar.identifier
        components.timeZone = system.timeZone
        switch weekStart {
        case .system: break
        case .monday: components.firstDayOfWeek = .monday
        case .sunday: components.firstDayOfWeek = .sunday
        }
        if let language {
            components.languageComponents = Locale.Language.Components(identifier: language.rawValue)
        }
        return Locale(components: components)
    }
}

public protocol NativeInterfaceStore: Sendable {
    func read() async throws -> NativeInterfacePreferences
    func save(_ value: NativeInterfacePreferences, expectedRevision: Revision) async throws
        -> NativeInterfacePreferences
}

extension Locale {
    public var withFinancialMonths: Locale {
        let shared: [Calendar.Identifier] = [.gregorian, .iso8601, .buddhist, .japanese, .republicOfChina]
        guard !shared.contains(calendar.identifier) else { return self }
        var components = Locale.Components(locale: self)
        components.calendar = .gregorian
        return Locale(components: components)
    }
}
