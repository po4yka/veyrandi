import Foundation
import Testing
import VeyrandiCore

@Suite("Experience records")
struct ExperienceRecordsTests {
    @Test("Calendar preferences accept weekdays 1 to 7 and reject others")
    func weekdayRange() throws {
        for weekday in 1...7 {
            #expect(try CalendarPreferences(firstWeekday: weekday, timeZoneID: "UTC").firstWeekday == weekday)
        }
        for weekday in [0, 8, -1] {
            #expect(throws: DomainValidationError.invalidValue("calendar preferences")) {
                try CalendarPreferences(firstWeekday: weekday, timeZoneID: "UTC")
            }
        }
    }

    @Test("Calendar preferences accept canonical time zones and reject legacy abbreviations")
    func timeZone() throws {
        for zone in ["America/New_York", "Europe/Berlin", "UTC"] {
            #expect(try CalendarPreferences(firstWeekday: 1, timeZoneID: zone).timeZoneID == zone)
        }
        for zone in ["EST", "PST", "IST", ""] {
            #expect(throws: DomainValidationError.invalidValue("calendar preferences"), "\(zone)") {
                try CalendarPreferences(firstWeekday: 1, timeZoneID: zone)
            }
        }
    }

    @Test("The week starts on ISO Monday by default")
    func defaultWeekStart() throws {
        #expect(try CalendarPreferences(timeZoneID: "UTC").firstWeekday == 1)
    }

    @Test("The Foundation weekday follows the ISO weekday")
    func foundationWeekday() throws {
        let expected = [1: 2, 2: 3, 3: 4, 4: 5, 5: 6, 6: 7, 7: 1]
        for (iso, foundation) in expected {
            let preferences = try CalendarPreferences(firstWeekday: iso, timeZoneID: "UTC")
            #expect(preferences.foundationFirstWeekday == foundation, "ISO \(iso)")
        }
    }

    @Test("Settings records keep their values and the default privacy is the most private")
    func settingsValues() throws {
        let calendar = try CalendarPreferences(firstWeekday: 1, timeZoneID: "Europe/Berlin")
        let eur = try Currency(code: "EUR")
        let settings = AppSettings(language: .russian, reportingCurrency: eur, calendar: calendar)
        #expect(settings.language == .russian)
        #expect(settings.reportingCurrency == eur)
        #expect(settings.calendar == calendar)

        let owner = EntityID<LocalIdentity>()
        let person = PersonSettings(owner: owner)
        #expect(person.owner == owner)
        #expect(person.privacy == PrivacyPreferences())
        #expect(!person.privacy.hideAmounts && !person.privacy.diagnosticsEnabled)
        #expect(person.presentation == PresentationPreferences())
        #expect(person.presentation.appearance == .system && person.presentation.showSignedAmounts)
    }

    @Test("Entitlement evidence rejects an empty product and is current only in state and interval")
    func entitlements() throws {
        let owner = EntityID<LocalIdentity>()
        let issued = Date(timeIntervalSince1970: 100)
        let open = try GrantValidity(issuedAt: issued)
        #expect(throws: DomainValidationError.invalidValue("entitlement product")) {
            try EntitlementEvidence(owner: owner, productID: "", validity: open, state: .current)
        }
        for state in [EntitlementState.observed, .expired, .revoked, .unknown] {
            let evidence = try EntitlementEvidence(owner: owner, productID: "pro", validity: open, state: state)
            #expect(throws: DomainValidationError.invalidState("entitlement not current")) {
                try evidence.requireCurrent(at: issued)
            }
        }
        let current = try EntitlementEvidence(owner: owner, productID: "pro", validity: open, state: .current)
        try current.requireCurrent(at: issued)

        let limited = try GrantValidity(issuedAt: issued, expiresAt: Date(timeIntervalSince1970: 200))
        let lapsed = try EntitlementEvidence(owner: owner, productID: "pro", validity: limited, state: .current)
        try lapsed.requireCurrent(at: Date(timeIntervalSince1970: 199))
        #expect(throws: DomainValidationError.expired) {
            try lapsed.requireCurrent(at: Date(timeIntervalSince1970: 200))
        }
        #expect(throws: DomainValidationError.self) { try lapsed.requireCurrent(at: Date(timeIntervalSince1970: 99)) }
    }

    @Test("Dashboard block kinds are the blocks of the design")
    func dashboardKinds() {
        let names = DashboardBlockKind.allCases.map { String(describing: $0) }
        #expect(
            Set(names)
                == [
                    "cashFlow", "accounts", "upcomingPayments", "categories", "context", "insights", "capital",
                    "plans", "budget", "subscriptions", "goals", "debt", "week", "topSpending", "netWorth",
                    "liabilities", "assets", "dayCount",
                ])
        #expect(names.count == 18)
    }

    @Test("A layout of the default dashboard blocks keeps its order")
    func defaultLayoutOrder() throws {
        let kinds: [DashboardBlockKind] = [
            .cashFlow, .accounts, .upcomingPayments, .categories, .context, .insights,
        ]
        let layout = try DashboardLayout(
            metadata: RecordMetadata(spaceID: SpaceID(), createdAt: Date(timeIntervalSince1970: 0)),
            owner: EntityID<LocalIdentity>(),
            blocks: kinds.map { DashboardBlock(kind: $0) })
        #expect(layout.blocks.map(\.kind) == kinds)
    }

    @Test("A layout holds each block kind once and may be empty or fully hidden")
    func layoutValidation() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID(), createdAt: Date(timeIntervalSince1970: 0))
        let owner = EntityID<LocalIdentity>()
        let id = EntityID<DashboardLayout>()
        func layout(_ blocks: [DashboardBlock]) throws -> DashboardLayout {
            try DashboardLayout(id: id, metadata: metadata, owner: owner, blocks: blocks)
        }
        #expect(throws: DomainValidationError.duplicateIdentity) {
            try layout([DashboardBlock(kind: .accounts), DashboardBlock(kind: .accounts, hidden: true)])
        }
        #expect(try layout([]).blocks.isEmpty)
        let hidden = try layout([.init(kind: .cashFlow, hidden: true), .init(kind: .insights, hidden: true)])
        #expect(hidden.blocks.allSatisfy { $0.hidden })
        let kinds: [DashboardBlockKind] = [.cashFlow, .accounts]
        let first = try layout(kinds.map { DashboardBlock(kind: $0) })
        let second = try layout(kinds.map { DashboardBlock(kind: $0) })
        #expect(first == second)
    }
}
