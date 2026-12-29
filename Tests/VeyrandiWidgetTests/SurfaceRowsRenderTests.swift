import SwiftUI
import Testing
import VeyrandiApplication
import VeyrandiCore
import Vision
import WidgetKit

@MainActor
@Suite("Widget rows render")
struct SurfaceRowsRenderTests {
    private let names = ["Rent", "Phone", "Netflix", "Insurance"]

    private func page(_ typeSize: DynamicTypeSize) throws -> SurfacePage {
        let day = try FinancialDate(year: 2026, month: 12, day: 3)
        let items = try names.enumerated().map { index, name in
            SystemSurfaceUpcoming.Item(
                id: name, date: try FinancialDate(year: 2026, month: 12, day: 4 + index), title: name,
                amount: SystemSurfaceAmount(try Money("25", currency: .eur)), kind: .subscription, eventID: nil,
                subscriptionID: UUID(), accountName: nil)
        }
        let content = SystemSurfaceContent(
            spaceID: UUID(), spaceName: "Personal", reportingCurrency: "EUR", cashFlow: nil, budgets: [], accounts: nil,
            upcoming: SystemSurfaceUpcoming(
                horizonEnd: try FinancialDate(year: 2026, month: 12, day: 17),
                total: SystemSurfaceAmount(try Money("100", currency: .eur)), items: items),
            netWorth: nil, trips: [], subscriptions: SystemSurfaceSubscriptions(activeCount: 4, monthlyCost: nil))
        let snapshot = SystemSurfaceSnapshot(
            generatedAt: try Date("2026-12-03T12:00:00Z", strategy: .iso8601), day: day, timeZoneID: "GMT",
            localeIdentifier: "en", amountsHidden: false, state: .ready(content))
        return SurfacePage(
            snapshot: snapshot, content: content, disclosure: .shown, family: .systemMedium, day: day,
            text: SystemSurfaceText(localeIdentifier: "en"), typeSize: typeSize)
    }

    private func renderedText(_ typeSize: DynamicTypeSize) throws -> String {
        let renderer = ImageRenderer(
            content: UpcomingView(page: try page(typeSize))
                .frame(width: 317, height: 132)
                .padding(16)
                .background(Color.white)
                .environment(\.colorScheme, .light)
                .environment(\.dynamicTypeSize, typeSize)
                .environment(\.locale, Locale(identifier: "en")))
        renderer.scale = 3
        let image = try #require(renderer.cgImage, "The widget view renders.")
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.usesLanguageCorrection = false
        try VNImageRequestHandler(cgImage: image).perform([request])
        return (request.results ?? []).compactMap { $0.topCandidates(1).first?.string }.joined(separator: "\n")
    }

    @Test(arguments: [(DynamicTypeSize.large, 3), (.accessibility1, 1)])
    func aMediumListShowsTheRowsThatFitAndCountsThem(typeSize: DynamicTypeSize, shown: Int) throws {
        let text = try renderedText(typeSize)
        #expect(text.components(separatedBy: "€25.00").count - 1 == shown, "\(text)")
        #expect(text.contains("\(shown) of 4 items"), "\(text)")
    }
}
