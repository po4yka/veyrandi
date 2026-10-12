public import Foundation

public enum AppLanguage: String, Hashable, Sendable, CaseIterable {
    case english = "en", russian = "ru"
}

public struct CalendarPreferences: Hashable, Sendable {
    /// ISO weekday of the first day of the week: Monday is 1 and Sunday is 7. This is the numbering that
    /// recurrence rules use. Use `foundationFirstWeekday` for `Calendar.firstWeekday`.
    public let firstWeekday: Int
    public let timeZoneID: String

    /// The same weekday in the Foundation numbering: Sunday is 1 and Saturday is 7.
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

/// The first eight kinds are the DESIGN.md dashboard block table; the last four are the optional blocks that
/// the design text names (budget, subscriptions, goals, debt).
public enum DashboardBlockKind: Hashable, Sendable, CaseIterable {
    case cashFlow, accounts, upcomingPayments, categories, context, insights, capital, plans
    case budget, subscriptions, goals, debt
}

public struct DashboardBlock: Hashable, Sendable {
    public let kind: DashboardBlockKind
    public let hidden: Bool

    public init(kind: DashboardBlockKind, hidden: Bool = false) {
        self.kind = kind
        self.hidden = hidden
    }
}

/// The blocks in the person's order. A kind appears at most once, so the kind identifies the block. An empty or
/// fully hidden layout is valid; the design gives that state its own screen.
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

/// Evidence metadata only. Constructing it does not validate a StoreKit transaction.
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
