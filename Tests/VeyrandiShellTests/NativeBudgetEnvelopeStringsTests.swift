import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

@testable import VeyrandiUI

/// The words of the budget envelopes, the Check group, Cover, Remove, and the Undo notice. The views are iOS only,
/// so these tests read the same catalog entries through `Localizer` in both languages.
@Suite("Budget envelope strings")
@MainActor
struct NativeBudgetEnvelopeStringsTests {
    private let english = Localizer(locale: englishLocale)
    private let russian = Localizer(locale: russianLocale)

    private func money(_ amount: String) throws -> Money { try Money(amount, currency: .eur) }

    @Test("Each warning is one sentence with its amounts in both languages")
    func warningSentences() throws {
        let warnings: [(NativeBudgetWarning.Kind, String, String)] = [
            (
                .noIncome(limits: try money("400")), "Limits add up to ••••. No income is recorded this month.",
                "Лимиты в сумме: ••••. В этом месяце нет записанных доходов."
            ),
            (
                .overIncome(limits: try money("400"), income: try money("300")),
                "Limits add up to ••••. Income recorded this month is ••••.",
                "Лимиты в сумме: ••••. Доход за этот месяц: ••••."
            ),
            (
                .overCash(limits: try money("400"), cash: try money("10")),
                "Limits add up to ••••. You hold •••• in cash accounts.", "Лимиты в сумме: ••••. На ваших счетах: ••••."
            ),
            (
                .belowSpent(rule: .init(), name: "Eating out", spent: try money("168.40"), limit: try money("120")),
                "Eating out is already over: •••• spent, limit ••••.",
                "Eating out: уже перерасход, потрачено ••••, лимит ••••."
            ),
        ]
        for (kind, englishText, russianText) in warnings {
            let warning = NativeBudgetWarning(kind: kind)
            #expect(NativeBudgetWarningText.text(warning, locale: englishLocale, hidden: true) == englishText)
            #expect(NativeBudgetWarningText.text(warning, locale: russianLocale, hidden: true) == russianText)
            #expect(NativeBudgetWarningText.symbol(warning) == "exclamationmark.triangle")
        }
    }

    @Test("A shown warning uses the exact amount and hides nothing else")
    func shownAmounts() throws {
        let warning = NativeBudgetWarning(
            kind: .belowSpent(rule: .init(), name: "Eating out", spent: try money("168.40"), limit: try money("120")))
        #expect(
            NativeBudgetWarningText.text(warning, locale: englishLocale, hidden: false)
                == "Eating out is already over: €168.40 spent, limit €120.00.")
    }

    @Test(
        "The categories without an envelope take a plural count",
        arguments: [
            (
                1, "Without an envelope: 1 category, •••• spent this month.",
                "Без конверта: 1 категория, потрачено за месяц ••••."
            ),
            (
                3, "Without an envelope: 3 categories, •••• spent this month.",
                "Без конверта: 3 категории, потрачено за месяц ••••."
            ),
            (
                5, "Without an envelope: 5 categories, •••• spent this month.",
                "Без конверта: 5 категорий, потрачено за месяц ••••."
            ),
        ]
    )
    func unbudgetedPlural(count: Int, englishText: String, russianText: String) throws {
        let warning = NativeBudgetWarning(kind: .unbudgeted(count: count, spent: try money("30")))
        #expect(NativeBudgetWarningText.text(warning, locale: englishLocale, hidden: true) == englishText)
        #expect(NativeBudgetWarningText.text(warning, locale: russianLocale, hidden: true) == russianText)
        #expect(NativeBudgetWarningText.symbol(warning) == "info.circle")
    }

    @Test(
        "Each notice text resolves in both languages",
        arguments: [
            (NativeBudgetUndoNotice.Message.created, "Бюджет создан"),
            (.saved, "Бюджет сохранён"),
            (.removed, "Бюджет удалён"),
            (.allocationChanged, "Распределение бюджета изменено"),
            (.reviewChanged, "Основание проверки изменилось"),
            (.couldNotSave, "Не удалось сохранить"),
            (
                .unknownOutcome,
                "Результат сохранения неизвестен. Повторите исходную команду или проверьте её результат."
            ),
            (.reservedCash, "Освободите зарезервированные деньги, прежде чем удалять бюджет."),
        ]
    )
    func noticeTexts(message: NativeBudgetUndoNotice.Message, russianText: String) {
        let key = String.LocalizationValue(message.key)
        #expect(english(key) == message.key)
        #expect(russian(key) == russianText)
    }

    @Test("The Cover sentences keep the order of their arguments")
    func coverSentences() {
        let amount = "5,00 €", source = "Продукты", target = "Кафе"
        #expect(russian("Cover \(target)") == "Покрыть конверт «Кафе»")
        #expect(russian("Cover \(target) overspend") == "Покрыть перерасход: Кафе")
        #expect(russian("Move \(amount)") == "Перенести 5,00 €")
        let move = russian("Move \(amount) from \(source) to \(target).")
        #expect(move == "Перенести 5,00 € из конверта «Продукты» в «Кафе».")
        #expect(russian("\(source) limit: \(amount) → \(amount)") == "Лимит «Продукты»: 5,00 € → 5,00 €")
        #expect(russian("\(source) · \(amount) available") == "Продукты · доступно 5,00 €")
        #expect(english("Move \(amount) from \(source) to \(target).") == "Move 5,00 € from Продукты to Кафе.")
    }

    @Test(
        "The plain commands resolve in both languages",
        arguments: [
            ("Undo", "Отменить"), ("Envelopes", "Конверты"), ("Check", "Проверка"), ("Budget limit", "Лимит бюджета"),
            ("Remove budget", "Удалить бюджет"), ("Remove envelope", "Удалить конверт"),
            ("Add an envelope", "Добавить конверт"), ("Cover overspend", "Покрыть перерасход"),
            ("Review limits", "Проверить лимиты"), ("No warnings.", "Предупреждений нет."),
        ]
    )
    func plainCommands(englishText: String, russianText: String) {
        #expect(english(String.LocalizationValue(englishText)) == englishText)
        #expect(russian(String.LocalizationValue(englishText)) == russianText)
    }

    @Test("Hidden mode shows one row instead of the Check results")
    func hiddenCheckRows() throws {
        let warning = NativeBudgetWarning(kind: .noIncome(limits: try money("400")))
        #expect(NativeBudgetWarningText.rows([warning], hidden: true) == [.amountsHidden])
        #expect(NativeBudgetWarningText.rows([], hidden: true) == [.amountsHidden])
        #expect(NativeBudgetWarningText.rows([], hidden: false) == [.noWarnings])
        #expect(NativeBudgetWarningText.rows([warning], hidden: false) == [.warning(warning)])
        #expect(russian("Amounts are hidden") == "Суммы скрыты")
    }

    @Test("An envelope limit of zero or below its confirmed moves has a Save reason")
    func envelopeSaveReasons() throws {
        let space = SpaceID()
        var input = NativeBudgetInput(
            spaceID: space, anchor: try FinancialDate(year: 2026, month: 9, day: 1),
            horizonEnd: try FinancialDate(year: 2026, month: 10, day: 31))
        input.name = "Household"; input.currency = .eur
        input.envelopes = [.init(categoryID: .init())]
        let rule = input.envelopes[0].ruleID
        let minimums = [rule: try money("30")]
        func texts(_ value: String) -> NativeBudgetFormAmounts.Texts {
            .init(limit: "", cap: "", envelopes: [rule: value])
        }
        let zero = NativeBudgetFormAmounts.reasons(input, texts: texts("0"), locale: englishLocale, minimums: [:])
        #expect(zero == [rule: .notPositive])
        #expect(NativeBudgetFormAmounts.save(input, texts: texts("0"), locale: englishLocale) == nil)
        let low = NativeBudgetFormAmounts.reasons(
            input, texts: texts("29.99"), locale: englishLocale, minimums: minimums)
        #expect(low == [rule: .belowMoves(minimum: try money("30"))])
        #expect(
            NativeBudgetFormAmounts.save(input, texts: texts("29.99"), locale: englishLocale, minimums: minimums)
                == nil)
        #expect(
            NativeBudgetFormAmounts.save(input, texts: texts("30"), locale: englishLocale, minimums: minimums)?
                .envelopes == [rule: try money("30")])
        #expect(
            NativeBudgetFormAmounts.text(.notPositive, name: "Groceries", locale: russianLocale, hidden: false)
                == "Введите лимит больше нуля.")
        let below = NativeBudgetFormAmounts.Reason.belowMoves(minimum: try money("30"))
        #expect(
            NativeBudgetFormAmounts.text(below, name: "Groceries", locale: englishLocale, hidden: false)
                == "Groceries needs at least €30.00 for confirmed limit moves.")
        #expect(
            NativeBudgetFormAmounts.text(below, name: "Продукты", locale: russianLocale, hidden: true)
                == "Для конверта «Продукты» нужно не меньше •••• из-за подтверждённых переносов лимита.")
    }

    @Test("An empty or invalid envelope limit has a Save reason, and the hint names the envelope")
    func emptyAndInvalidEnvelopeReasons() throws {
        var input = NativeBudgetInput(
            spaceID: SpaceID(), anchor: try FinancialDate(year: 2026, month: 9, day: 1),
            horizonEnd: try FinancialDate(year: 2026, month: 10, day: 31))
        input.name = "Household"; input.currency = .eur
        input.envelopes = [.init(categoryID: .init()), .init(categoryID: .init())]
        let first = input.envelopes[0].ruleID, second = input.envelopes[1].ruleID
        let texts = NativeBudgetFormAmounts.Texts(limit: "", cap: "", envelopes: [first: " ", second: "abc"])
        let reasons = NativeBudgetFormAmounts.reasons(input, texts: texts, locale: englishLocale, minimums: [:])
        #expect(reasons == [first: .noLimit, second: .notValid(text: "abc")])
        #expect(NativeBudgetFormAmounts.save(input, texts: texts, locale: englishLocale) == nil)
        #expect(
            NativeBudgetFormAmounts.text(.noLimit, name: "Groceries", locale: russianLocale, hidden: false)
                == "Без лимита")
        #expect(
            NativeBudgetFormAmounts.text(
                .notValid(text: "abc"), name: "Groceries", locale: englishLocale, hidden: false) == "Not valid: abc")
        #expect(
            NativeBudgetFormAmounts.text(
                .notValid(text: "abc"), name: "Groceries", locale: russianLocale, hidden: true) == "Некорректно: ••••")
        #expect(
            NativeBudgetFormAmounts.hint(.noLimit, name: "Groceries", locale: englishLocale, hidden: false)
                == "Groceries: Enter a limit above zero.")
        #expect(
            NativeBudgetFormAmounts.hint(.notPositive, name: "Продукты", locale: russianLocale, hidden: false)
                == "Продукты: Введите лимит больше нуля.")
        let named: [EntityID<BudgetRule>: NativeBudgetFormAmounts.ReasonText] = [
            second: .init(row: "second", hint: "Second"), first: .init(row: "first", hint: "First"),
        ]
        #expect(NativeBudgetFormAmounts.first(named, in: input) == "First")
    }

    @Test("The Cover amount and the envelope remove label name their subject")
    func namedLabels() {
        #expect(russian("Amount · \("EUR")") == "Сумма · EUR")
        #expect(english("Remove \("Eating out") envelope") == "Remove Eating out envelope")
        #expect(russian("Remove \("Кафе") envelope") == "Удалить конверт «Кафе»")
        #expect(russian("Check save status") == "Проверить статус сохранения")
    }

    @Test("A notice without a receipt has no Undo, and a dismiss clears it")
    func noticeStates() {
        let notice = NativeBudgetUndoNotice()
        #expect(notice.message == nil && !notice.canUndo && !notice.canRetry)
        notice.post(.allocationChanged)
        #expect(notice.message == .allocationChanged && !notice.canUndo)
        notice.clear()
        #expect(notice.message == nil && notice.undo == nil)
        // A save whose receipt cannot be read clears an older notice, so Undo never reverses an older write.
        notice.post(.allocationChanged)
        notice.postSave(original: nil, budgetID: .init(), read: nil)
        #expect(notice.message == nil && !notice.canUndo)
    }
}
