#if os(iOS)
    import Foundation
    import Testing
    import VeyrandiApplication
    import VeyrandiCore

    @testable import VeyrandiUI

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
#endif
