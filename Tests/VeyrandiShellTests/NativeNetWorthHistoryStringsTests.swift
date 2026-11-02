// MemberImportVisibility needs Foundation for the String.LocalizationValue interpolation members;
// the unused_import analyzer does not see member-only uses.
// swiftlint:disable:next unused_import
import Foundation
import Testing

@testable import VeyrandiUI

/// The strings of the net worth history, the snapshot list, and the share-of-assets text. The views are iOS only,
/// so these tests read the same catalog entries through `Localizer` in both languages. The percent takes its
/// place as one argument, because Russian puts the word after it.
@Suite("Net worth history strings")
struct NativeNetWorthHistoryStringsTests {
    private let english = Localizer(locale: englishLocale)
    private let russian = Localizer(locale: russianLocale)

    @Test("The title and the range choices resolve in both languages")
    func titleAndRangesResolve() {
        #expect(english("Net worth history") == "Net worth history")
        #expect(russian("Net worth history") == "История чистого капитала")
        #expect(english("Net worth history range") == "Net worth history range")
        #expect(russian("Net worth history range") == "Период истории чистого капитала")
        #expect(english("3 months") == "3 months")
        #expect(russian("3 months") == "3 мес.")
        #expect(english("All") == "All")
        #expect(russian("All") == "Всё время")
    }

    @Test("The captions and the empty state resolve in both languages")
    func captionsResolve() {
        #expect(
            english("Fewer than three snapshots. The chart starts at the third month end.")
                == "Fewer than three snapshots. The chart starts at the third month end.")
        #expect(
            russian("Fewer than three snapshots. The chart starts at the third month end.")
                == "Снимков меньше трёх. График появится, когда их будет три.")
        #expect(
            english("A missing snapshot breaks the line. No change is inferred across it.")
                == "A missing snapshot breaks the line. No change is inferred across it.")
        #expect(
            russian("A missing snapshot breaks the line. No change is inferred across it.")
                == "Пропущенный снимок разрывает линию. Изменение через разрыв не вычисляется.")
        #expect(english("No available snapshots") == "No available snapshots")
        #expect(russian("No available snapshots") == "Нет доступных снимков")
    }

    @Test("The snapshot list, its kinds, and its action resolve in both languages")
    func snapshotListResolves() {
        #expect(english("Snapshots") == "Snapshots")
        #expect(russian("Snapshots") == "Снимки")
        #expect(english("Completed month end") == "Completed month end")
        #expect(russian("Completed month end") == "Конец завершённого месяца")
        #expect(english("Current period") == "Current period")
        #expect(russian("Current period") == "Текущий период")
        #expect(english("Show snapshot") == "Show snapshot")
        #expect(russian("Show snapshot") == "Показать снимок")
    }

    @Test("The share of assets takes the percent as one argument")
    func shareOfAssetsTakesThePercent() {
        let shown = "67%"
        // The Russian percent sign follows a narrow no-break space (OverviewPresentation.percentage).
        let shownRussian = "67\u{202F}%"
        #expect(english("\(shown) of assets") == "67% of assets")
        #expect(russian("\(shownRussian) of assets") == "67\u{202F}% от активов")
    }

    @Test("The change since a date takes the date as one argument")
    func changeSinceTakesTheDate() {
        let day = "Aug 31, 2026"
        let dayRussian = "31 авг. 2026 г."
        #expect(english("Change since \(day)") == "Change since Aug 31, 2026")
        #expect(russian("Change since \(dayRussian)") == "Изменение с 31 авг. 2026 г.")
    }
}
