import Foundation
import SwiftUI
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

@MainActor
struct NativeSchedulePreviewTests {
    private let locale = Locale(identifier: "en_US")
    private let instant = Date(timeIntervalSince1970: 1_769_817_600)

    private func fields() throws -> NativeSubscriptionFields {
        let day = try FinancialDate(year: 2026, month: 1, day: 31)
        var fields = NativeSubscriptionFields(original: nil, spaceID: SpaceID(), day: day, locale: locale)
        fields.name = "News"
        fields.currency = .eur
        fields.amount = "9.99"
        fields.timeZoneIdentifier = "UTC"
        return fields
    }

    @Test func aChosenServiceSetsTheTypeOnlyWhenThePersonChoseNone() throws {
        let netflix = try #require(NativeServiceCatalog.brand("netflix"))
        var draft = try fields()
        draft.choose(netflix)
        #expect(draft.service == "netflix" && draft.kind == .video && draft.name == "News" && draft.amount == "9.99")
        draft.kind = .software
        draft.choose(nil)
        draft.choose(netflix)
        #expect(draft.kind == .software)
    }

    @Test func anEditKeepsAServiceThatTheCatalogDoesNotHave() throws {
        let original = try NativeSubscriptionEditing.profile(
            fields().plan(locale: locale, at: instant), profile: .init(service: "gone-service"), at: instant)
        var edit = NativeSubscriptionFields(
            original: original, spaceID: original.subscription.metadata.spaceID, day: original.horizon.start,
            locale: locale)
        edit.website = "example.com"
        let saved = try edit.plan(locale: locale, at: instant)
        #expect(saved.subscription.profile.service == "gone-service" && saved.subscription.profile.website != nil)
    }

    @Test func missingDayPolicyAndFixedEndAreVisibleBeforeSave() throws {
        var draft = try fields()
        let points = try #require(draft.schedulePreview(locale: locale, at: instant))
        #expect(points.map(\.day.month) == [1, 2, 3])
        #expect(points.map(\.day.day) == [31, 28, 31])
        let amount = try Money("9.99", currency: .eur)
        #expect(points.allSatisfy { $0.amount == amount && !$0.estimated })
        draft.missingDay = .skip
        let skipped = try #require(draft.schedulePreview(locale: locale, at: instant))
        #expect(skipped.map(\.day.month) == [1, 3, 5])
        draft.fixedTerm = true
        draft.end = try FinancialDate(year: 2026, month: 2, day: 28)
        #expect(draft.schedulePreview(locale: locale, at: instant)?.map(\.day) == [draft.start])
    }

    @Test func trialKeepsTheReviewedCalendarAndOnlyZeroesMonthlyNormalization() throws {
        var draft = try fields()
        draft.accessKind = .trial
        draft.accessEnd = try FinancialDate(year: 2026, month: 2, day: 28)
        draft.horizonEnd = try FinancialDate(year: 2026, month: 5, day: 31)
        let points = try #require(draft.schedulePreview(locale: locale, at: instant))
        let basis = try CalculationReadBasis(
            spaceID: draft.scope, principal: .init(), storeID: UUID(), storeGeneration: .initial,
            accessRevision: .init(spaceID: draft.scope, generation: .initial))
        let read = try FinancialEngineRead(ledger: .init(spaceID: draft.scope), basis: basis)
        let review = try NativeSubscriptionPreparation.prepare(
            .init(
                proposed: draft.plan(locale: locale, at: instant), original: nil, operationID: UUID(),
                cutoff: draft.today, timeZoneIdentifier: draft.timeZoneIdentifier),
            read: read, deviceID: UUID(), at: instant)
        let value = try #require(review.calculation.value)
        #expect(value.scheduledDates.map(\.month) == [1, 2, 3, 4, 5])
        #expect(value.scheduledDates.map(\.day) == [31, 28, 31, 30, 31])
        #expect(value.scheduled.target?.value == ExactRational(try ExactDecimal("49.95")))
        #expect(value.normalizedMonthly.target?.value == .zero)
        #expect(points.map(\.day) == Array(value.scheduledDates.prefix(3)))
        let charge = try Money("9.99", currency: .eur)
        #expect(points.allSatisfy { $0.amount == charge && !$0.estimated })
    }

    @Test func unknownVariableAndInvalidChargesHaveDistinctPreviews() throws {
        var draft = try fields()
        draft.priceVaries = true
        draft.lowest = "8"
        draft.highest = "11"
        let variable = try #require(draft.schedulePreview(locale: locale, at: instant))
        #expect(variable.count == 3)
        #expect(variable.allSatisfy { $0.estimated })
        draft.amount = "12"
        #expect(draft.schedulePreview(locale: locale, at: instant) == nil)
        draft.unknownCharge = true
        let unknown = try #require(draft.schedulePreview(locale: locale, at: instant))
        #expect(unknown.map(\.day) == variable.map(\.day))
        #expect(unknown.allSatisfy { $0.amount == nil })
    }
}

extension NativeSchedulePreviewTests {
    @Test func editingPreservesEachScheduleAndTheOriginalChargeRange() throws {
        for cycle in SubscriptionCycle.allCases {
            var draft = try fields()
            draft.cycle = cycle
            draft.priceVaries = true
            draft.lowest = "7"
            draft.highest = "15"
            draft.hour = 10
            draft.minute = 15
            let original = try draft.plan(locale: locale, at: instant)
            let edit = NativeSubscriptionFields(
                original: original, spaceID: draft.scope, day: draft.today, locale: locale)
            #expect(edit.cycle == cycle)
            #expect(edit.hour == 10 && edit.minute == 15)
            #expect(edit.priceVaries && edit.lowest == "7" && edit.highest == "15")
            #expect(edit.inputIssue(locale: locale) == nil)
            let saved = try edit.plan(locale: locale, at: instant)
            #expect(saved.subscription.id == original.subscription.id)
            #expect(saved.terms.last?.charge == original.terms.last?.charge)
        }
    }

    @Test func invalidNameCurrencyScheduleAndServiceDatesPreventPreview() throws {
        var draft = try fields()
        func issue() -> LocalizedStringKey? { draft.inputIssue(locale: locale) }
        draft.name = " "
        #expect(issue() == "Enter a name.")
        draft.name = "Radio"
        draft.currency = nil
        #expect(issue() == "Choose the charge currency.")
        #expect(!draft.chargeIsValid(locale: locale))
        #expect(throws: DomainValidationError.missingReference("subscription currency")) {
            try draft.plan(locale: locale, at: instant)
        }
        draft.currency = .eur
        draft.cycle = .weekly
        draft.weekdays = []
        #expect(issue() == "Choose at least one weekday.")
        draft.weekdays = [1]
        draft.timeZoneIdentifier = "No/Such_Zone"
        #expect(issue() == "Choose a valid time zone.")
        draft.timeZoneIdentifier = "UTC"
        draft.fixedTerm = true
        draft.end = try FinancialDate(year: 2026, month: 1, day: 30)
        #expect(issue() == "Check the renewal dates.")
        draft.fixedTerm = false
        draft.accessKind = .trial
        draft.accessEnd = draft.end
        #expect(issue() == "Check the access dates.")
        #expect(draft.schedulePreview(locale: locale, at: instant) == nil)
    }

    @Test func serviceAndReactivationResetOnlyTheRelevantScheduleFields() throws {
        var draft = try fields()
        draft.interval = 3
        for service in NativeSubscriptionService.all {
            draft.apply(service)
            #expect(draft.name == service.name && draft.kind == service.kind)
            #expect(draft.cycle == (service.cycle == .yearly ? .yearly : .monthly))
            #expect(draft.interval == 1)
        }
        draft.fixedTerm = true
        draft.startReactivation()
        #expect(draft.reactivating && !draft.fixedTerm)
        #expect(draft.anchor == draft.today && draft.start == draft.today)
        #expect(draft.amount == "9.99" && draft.currency == .eur)
    }

    #if os(macOS)
        @Test func switchingCurrencyRestoresTheThreeAmountsTogether() throws {
            var draft = try fields()
            let music = try #require(NativeSubscriptionService.all.first { $0.id == "music" })
            draft.start(name: "My music", service: music)
            #expect(draft.name == "My music" && draft.kind == music.kind)
            draft.lowest = "8"
            draft.highest = "12"
            draft.changeCurrency(to: .usd) { old, values in
                #expect(old == .eur)
                #expect(values.0 == "9.99" && values.1 == "8" && values.2 == "12")
                return ("13", "10", "16")
            }
            #expect(draft.currency == .usd)
            #expect(draft.amount == "13" && draft.lowest == "10" && draft.highest == "16")
            draft.setWeekday(1, selected: false)
            draft.setWeekday(3, selected: true)
            #expect(!draft.includesWeekday(1) && draft.includesWeekday(3))
        }
    #endif
}
