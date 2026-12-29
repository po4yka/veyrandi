import SwiftUI
import Testing
import UIKit
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

@testable import VeyrandiUI

@MainActor
struct IncomeComparisonFieldTests {
    @Test(
        "The saved income opens in the format of the locale and reads back to the same amount",
        arguments: [
            ("en_US", "2500.5"), ("ru_RU", "2500,5"), ("de_DE", "2500,5"),
            ("ar_EG", "\u{0662}\u{0665}\u{0660}\u{0660}\u{066B}\u{0665}"),
        ])
    func savedIncome(identifier: String, expected: String) async throws {
        let locale = Locale(identifier: identifier)
        let income = try Money("2500.50", currency: .eur)
        let session = NativeStatisticsSession(
            store: SavedIncomeStore(
                value: try .init(profile: .init(monthlyHouseholdIncome: income, adults: 1, children: 0))),
            reader: nil, now: { .distantPast })
        await session.load()
        let scene = try #require(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        window.rootViewController = UIHostingController(
            rootView: NativeIncomeComparisonPage().nativeStatistics(session).environment(\.locale, locale))
        window.isHidden = false
        defer { window.isHidden = true }
        window.layoutIfNeeded()
        let text = try #require(textField(in: window)?.text)
        #expect(text == expected)
        #expect(LocalizedMoneyInput.money(text, currency: .eur, locale: locale) == income)
    }

    private func textField(in view: UIView) -> UITextField? {
        if let field = view as? UITextField { return field }
        return view.subviews.lazy.compactMap { textField(in: $0) }.first
    }
}

private struct SavedIncomeStore: NativeStatisticsStore {
    let value: NativeStatisticsPreferences

    func read() -> NativeStatisticsPreferences { value }

    func save(_ value: NativeStatisticsPreferences, expectedRevision: Revision) -> NativeStatisticsPreferences { value }
}
