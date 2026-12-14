import SwiftUI
import Testing
import VeyrandiApplication
import VeyrandiCore
import Vision

@MainActor
@Suite("Life-time widget render")
struct LifeTimeWidgetRenderTests {
    private let day: FinancialDate
    private let moment: Date

    init() throws {
        day = try FinancialDate(year: 2026, month: 12, day: 3)
        moment = try Date("2026-12-03T12:00:00Z", strategy: .iso8601)
    }

    private func values() throws -> SystemSurfaceLifeTime {
        try SystemSurfaceLifeTime(
            days: 18_000, counted: day,
            total: .init(
                unit: .hours, number: Decimal(string: "12.5") ?? 0,
                period: FinancialDateRange(
                    start: FinancialDate(year: 2026, month: 12, day: 1),
                    end: FinancialDate(year: 2026, month: 12, day: 31)),
                asOf: day))
    }

    private func snapshot(
        amountsHidden: Bool = false, locked: Bool = false, lifeTime: SystemSurfaceLifeTime?
    ) -> SystemSurfaceSnapshot {
        SystemSurfaceSnapshot(
            generatedAt: moment, day: day, timeZoneID: "GMT", localeIdentifier: "en", amountsHidden: amountsHidden,
            state: locked ? .locked : .unavailable(.noSpace), lifeTime: lifeTime)
    }

    private func renderedText(_ snapshot: SystemSurfaceSnapshot?) throws -> String {
        let entry = LifeTimeEntry(date: moment, isPlaceholder: false, previewSnapshot: snapshot)
        let renderer = ImageRenderer(
            content: LifeTimeWidgetView(entry: entry)
                .frame(width: 170, height: 170)
                .background(Color.white)
                .environment(\.colorScheme, .light)
                .environment(\.locale, Locale(identifier: "en")))
        renderer.scale = 3
        let image = try #require(renderer.cgImage, "The widget view renders.")
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.usesLanguageCorrection = false
        try VNImageRequestHandler(cgImage: image).perform([request])
        return (request.results ?? []).compactMap { $0.topCandidates(1).first?.string }.joined(separator: "\n")
    }

    @Test func anEnabledWidgetDrawsTheDayCountAndTheMonthTotal() throws {
        let text = try renderedText(snapshot(lifeTime: try values()))
        #expect(text.contains("18,000"), "\(text)")
        #expect(text.contains("days left"), "\(text)")
        #expect(text.contains("12.5 h"), "\(text)")
    }

    @Test func hiddenAmountsDrawNoLifeTimeValue() throws {
        let text = try renderedText(snapshot(amountsHidden: true, lifeTime: try values()))
        #expect(!text.contains("18,000"), "\(text)")
        #expect(!text.contains("12.5"), "\(text)")
        #expect(text.contains("hidden"), "\(text)")
    }

    @Test func theLockDrawsNoLifeTimeValue() throws {
        let text = try renderedText(snapshot(locked: true, lifeTime: try values()))
        #expect(!text.contains("18,000"), "\(text)")
        #expect(!text.contains("12.5"), "\(text)")
        #expect(text.contains("Locked"), "\(text)")
    }

    @Test func aWidgetBeforeOptInDrawsNoLifeTimeValue() throws {
        let text = try renderedText(snapshot(lifeTime: nil))
        #expect(!text.contains("18,000"), "\(text)")
        #expect(text.contains("Turned off"), "\(text)")
    }

    @Test func aRevokedSnapshotDrawsNoLifeTimeValue() throws {
        try #require(
            SystemSurfaceSnapshotReader.read() == nil, "Another process left a widget snapshot on this device.")
        let text = try renderedText(nil)
        #expect(!text.contains("18,000"), "\(text)")
        #expect(text.contains("Open Veyrandi"), "\(text)")
    }
}
