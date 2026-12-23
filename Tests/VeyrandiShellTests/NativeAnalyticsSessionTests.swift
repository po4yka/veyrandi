import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
@testable import VeyrandiUI

@MainActor
struct NativeAnalyticsSessionTests {
    #if os(iOS)
        @Test(arguments: [
            ("en_US", "September 2026"), ("ru_RU", "Сентябрь 2026"), ("pt_BR", "Setembro 2026"),
            ("ja_JP", "2026年9月"), ("ko_KR", "2026년 9월"), ("zh_CN", "2026年9月"),
            ("vi_VN", "Tháng 9 năm 2026"),
            ("en_SA", "September 2026"), ("en_HU", "September 2026"),
        ])
        func theMonthRangeUsesTheMonthNamesOfTheOtherRoots(identifier: String, expected: String) throws {
            let locale = Locale(identifier: identifier)
            let day = try FinancialDate(year: 2026, month: 9, day: 22)
            let scope = try NativeAnalyticsScope(range: .month, containing: day, firstWeekday: 1)
            #expect(
                NativeAnalyticsText.name(of: scope, month: RootMonthRow.titles(in: locale), locale: locale) == expected)
        }
    #endif

    @Test func aPeriodChangeKeepsOnlyTheDisabledLeadUntilTheLatestReportArrives() async throws {
        let space = SpaceID()
        let read = try await EntryTestRepository(LedgerBook(spaceID: space)).read(spaceID: space)
        let day = try FinancialDate(year: 2026, month: 9, day: 22)
        let instant = Date(timeIntervalSince1970: 1_790_208_000)
        func input(_ range: NativeAnalyticsRange) throws -> NativeAnalyticsInput {
            let scope = try NativeAnalyticsScope(range: range, containing: day, firstWeekday: 1)
            return NativeAnalyticsInput(read: read, scope: scope, today: day, reportingCurrency: .eur)
        }
        let month = try input(.month)
        let week = try input(.week)
        let session = NativeAnalyticsSession()
        await session.reload(month) { try NativeAnalyticsResult(input: $0, instant: instant) }
        let started = AsyncStream<Void>.makeStream()
        let resume = AsyncStream<Void>.makeStream()
        let delayed = Task {
            await session.reload(week) { selection in
                started.continuation.finish()
                for await _ in resume.stream {}
                return try NativeAnalyticsResult(input: selection, instant: instant)
            }
        }
        for await _ in started.stream {}
        #expect(session.lead?.input == month)
        #expect(session.report == nil)
        #expect(session.categoriesReport == nil)
        #expect(session.snapshots.snapshot == nil)
        await session.reload(month) { try NativeAnalyticsResult(input: $0, instant: instant) }
        resume.continuation.finish()
        await delayed.value
        #expect(session.input == month)
        #expect(session.lead?.input == month)
        await session.reload(week) { _ in throw DomainValidationError.conflict }
        #expect(session.failed)
        #expect(session.lead == nil)
    }

    @Test func aSlowToggleCannotReplaceTheNextSelection() async throws {
        let space = SpaceID()
        let read = try await EntryTestRepository(LedgerBook(spaceID: space)).read(spaceID: space)
        let day = try FinancialDate(year: 2026, month: 9, day: 22)
        let scope = try NativeAnalyticsScope(range: .month, containing: day, firstWeekday: 1)
        let instant = Date(timeIntervalSince1970: 1_790_208_000)
        let all = NativeAnalyticsInput(read: read, scope: scope, today: day, reportingCurrency: .eur)
        let local = NativeAnalyticsInput(
            read: read, scope: scope, today: day, reportingCurrency: .eur, includesImported: false)
        let session = NativeAnalyticsSession()
        await session.reload(all) { try NativeAnalyticsResult(input: $0, instant: instant) }
        #expect(session.input == all)
        let started = AsyncStream<Void>.makeStream()
        let resume = AsyncStream<Void>.makeStream()
        let delayed = Task {
            await session.reload(local) { selection in
                started.continuation.finish()
                for await _ in resume.stream {}
                return try NativeAnalyticsResult(input: selection, instant: instant)
            }
        }
        for await _ in started.stream {}
        #expect(session.report == nil)
        #expect(session.lead == nil)
        #expect(session.input == nil)
        #expect(session.snapshots.snapshot == nil)
        await session.reload(all) { try NativeAnalyticsResult(input: $0, instant: instant) }
        resume.continuation.finish()
        await delayed.value
        #expect(session.input == all)
        #expect(session.report != nil)
        #expect(!session.failed)
    }
}
