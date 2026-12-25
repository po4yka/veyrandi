public import Foundation

public enum AppLanguage: String, Hashable, Sendable, CaseIterable {
    case english = "en", russian = "ru", latinAmericanSpanish = "es-419", brazilianPortuguese = "pt-BR"
    case french = "fr", german = "de", italian = "it", turkish = "tr", japanese = "ja", korean = "ko"
    case simplifiedChinese = "zh-Hans", traditionalChinese = "zh-Hant", arabic = "ar", indonesian = "id"
    case hindi = "hi", vietnamese = "vi", thai = "th", polish = "pl", ukrainian = "uk", dutch = "nl"
    case swedish = "sv", danish = "da", norwegian = "nb", finnish = "fi", hebrew = "he"

    public var locale: Locale { Locale(identifier: rawValue) }

    public var nativeName: String {
        let name = locale.localizedString(forIdentifier: rawValue) ?? rawValue
        return name.prefix(1).uppercased(with: locale) + name.dropFirst()
    }

    public init(matching locale: Locale) {
        let language = locale.language
        let isNorwegian = ["no", "nn"].contains(language.languageCode?.identifier)
        let code = isNorwegian ? Locale.LanguageCode("nb") : language.languageCode
        self =
            Self.allCases.first {
                let candidate = $0.locale.language
                return candidate.languageCode == code && candidate.script == language.script
            } ?? .english
    }

    public static func available(in localizations: [String]) -> [Self] {
        allCases.filter { localizations.contains($0.rawValue) }
    }
}

public struct CalendarPreferences: Hashable, Sendable {
    public let firstWeekday: Int
    public let timeZoneID: String

    public var foundationFirstWeekday: Int { firstWeekday % 7 + 1 }

    public init(firstWeekday: Int = 1, timeZoneID: String = TimeZone.current.identifier) throws {
        guard (1...7).contains(firstWeekday) else {
            throw DomainValidationError.invalidValue("calendar preferences")
        }
        try IntegrationValidation.requireTimeZone(timeZoneID, field: "calendar preferences")
        self.firstWeekday = firstWeekday
        self.timeZoneID = timeZoneID
    }
}

public struct AppSettings: Hashable, DomainEntity {
    public static let stableTag = "AppSettings"
    public let id: EntityID<Self>
    public let language: AppLanguage
    public let reportingCurrency: Currency
    public let calendar: CalendarPreferences

    public init(
        id: EntityID<Self> = .init(), language: AppLanguage, reportingCurrency: Currency,
        calendar: CalendarPreferences
    ) {
        self.id = id
        self.language = language
        self.reportingCurrency = reportingCurrency
        self.calendar = calendar
    }
}

public struct PrivacyPreferences: Hashable, Sendable {
    public let hideAmounts: Bool
    public let appLockEnabled: Bool
    public let detailedAuditEnabled: Bool
    public let diagnosticsEnabled: Bool
    public let discloseReminderDetails: Bool

    public init(
        hideAmounts: Bool = false, appLockEnabled: Bool = false, detailedAuditEnabled: Bool = false,
        diagnosticsEnabled: Bool = false, discloseReminderDetails: Bool = false
    ) {
        self.hideAmounts = hideAmounts
        self.appLockEnabled = appLockEnabled
        self.detailedAuditEnabled = detailedAuditEnabled
        self.diagnosticsEnabled = diagnosticsEnabled
        self.discloseReminderDetails = discloseReminderDetails
    }
}

public enum AppearancePreference: Hashable, Sendable {
    case system, light, dark
}

public struct PresentationPreferences: Hashable, Sendable {
    public let appearance: AppearancePreference
    public let reducedMotion: Bool
    public let showSignedAmounts: Bool

    public init(
        appearance: AppearancePreference = .system, reducedMotion: Bool = false, showSignedAmounts: Bool = true
    ) {
        self.appearance = appearance
        self.reducedMotion = reducedMotion
        self.showSignedAmounts = showSignedAmounts
    }
}

public struct PersonSettings: Hashable, DomainEntity {
    public static let stableTag = "PersonSettings"
    public let id: EntityID<Self>
    public let owner: EntityID<LocalIdentity>
    public let privacy: PrivacyPreferences
    public let presentation: PresentationPreferences

    public init(
        id: EntityID<Self> = .init(), owner: EntityID<LocalIdentity>, privacy: PrivacyPreferences = .init(),
        presentation: PresentationPreferences = .init()
    ) {
        self.id = id
        self.owner = owner
        self.privacy = privacy
        self.presentation = presentation
    }
}

public enum DashboardBlockKind: Hashable, Sendable, CaseIterable, Codable {
    case cashFlow, accounts, upcomingPayments, categories, context, insights, capital, plans
    case budget, subscriptions, goals, debt
    case week, topSpending, netWorth, liabilities, assets
    case dayCount
}

public struct DashboardBlock: Hashable, Sendable {
    public let kind: DashboardBlockKind
    public let hidden: Bool

    public init(kind: DashboardBlockKind, hidden: Bool = false) {
        self.kind = kind
        self.hidden = hidden
    }
}

public struct DashboardLayout: Hashable, DomainEntity {
    public static let stableTag = "DashboardLayout"
    public let id: EntityID<Self>
    public let metadata: RecordMetadata
    public let owner: EntityID<LocalIdentity>
    public let blocks: [DashboardBlock]

    public init(
        id: EntityID<Self> = .init(), metadata: RecordMetadata, owner: EntityID<LocalIdentity>,
        blocks: [DashboardBlock]
    ) throws {
        guard Set(blocks.map(\.kind)).count == blocks.count else { throw DomainValidationError.duplicateIdentity }
        self.id = id
        self.metadata = metadata
        self.owner = owner
        self.blocks = blocks
    }
}

public enum EntitlementState: Hashable, Sendable {
    case observed, current, expired, revoked, unknown
}

public struct EntitlementEvidence: Hashable, DomainEntity {
    public static let stableTag = "EntitlementEvidence"
    public let id: EntityID<Self>
    public let owner: EntityID<LocalIdentity>
    public let productID: String
    public let validity: GrantValidity
    public let state: EntitlementState

    public init(
        id: EntityID<Self> = .init(), owner: EntityID<LocalIdentity>, productID: String,
        validity: GrantValidity, state: EntitlementState
    ) throws {
        guard !productID.isEmpty else { throw DomainValidationError.invalidValue("entitlement product") }
        self.id = id
        self.owner = owner
        self.productID = productID
        self.validity = validity
        self.state = state
    }

    public func requireCurrent(at instant: Date) throws {
        guard state == .current else { throw DomainValidationError.invalidState("entitlement not current") }
        try validity.requireValid(at: instant)
    }
}
