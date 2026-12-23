import Testing
import VeyrandiApplication
import VeyrandiCore

private func day(_ month: Int = 9, _ day: Int = 24, year: Int = 2026) throws -> FinancialDate {
    try FinancialDate(year: year, month: month, day: day)
}

private func input(
    _ text: String, locale: String = "ar_SA", categories: [String] = []
) throws -> NativeCaptureInput {
    try NativeCaptureInput(
        source: .text, text: text, today: day(), localeIdentifier: locale, categoryNames: categories)
}

struct NativeCaptureArabicTests {
    @Test(arguments: [
        ("قهوة ٢٥ ريال", "25", "SAR"), ("قهوة بـ ٢٥ ريالًا", "25", "SAR"), ("قهوة ب25 ر.س", "25", "SAR"),
        ("قهوة ر.س ٢٥", "25", "SAR"), ("تلفاز ١٬٢٥٠٫٥٠ ريال سعودي", "1250.50", "SAR"),
        ("قهوة ٢٫٥٠٠ دينار كويتي", "2.500", "KWD"), ("كتاب 12 دولارًا", "12", "USD"),
        ("سيارة ٥ آلاف درهم إماراتي", "5000", "AED"), ("شقة ٢ مليون جنيه مصري", "2000000", "EGP"),
        ("قهوة ۲۵ يورو", "25", "EUR"), ("سيارة 25 ألفًا ريال", "25000", "SAR"), ("سيارة 25 الاف ريال", "25000", "SAR"),
        ("أرض 2 مليار ليرة لبنانية", "2000000000", "LBP"), ("قهوة 25 ريالًا سعوديًا", "25", "SAR"),
        ("كتاب 100 دولار كندي", "100", "CAD"), ("كتاب 10 دنانير كويتية", "10", "KWD"),
    ])
    func amountsAndCurrenciesAreRead(text: String, amount: String, code: String) throws {
        let item = try #require(NativeCaptureParser.parse(try input(text)).items.first)
        #expect(item.amount == (try ExactDecimal(amount)))
        #expect(item.currencyCode == code)
    }

    @Test(arguments: [
        ("٢٠/٩/٢٠٢٦ قهوة ٢٥ ريال", 9, 20, 2026), ("20 سبتمبر 2026 قهوة 25 ريال", 9, 20, 2026),
        ("٢٠ أيلول قهوة ٢٥ ريال", 9, 20, 2026), ("5 كانون الثاني قهوة 25 ريال", 1, 5, 2026),
        ("30 ديسمبر قهوة 25 ريال", 12, 30, 2025), ("أمس قهوة 25 ريال", 9, 23, 2026),
        ("أول أمس قهوة 25 ريال", 9, 22, 2026), ("قهوة 25 ريال اليوم", 9, 24, 2026),
        ("أمس الأول قهوة 25 ريال", 9, 22, 2026), ("بالأمس قهوة 25 ريال", 9, 23, 2026),
        ("قهوة 25 ريال 20 سبتمبر، 2026", 9, 20, 2026),
    ])
    func datesAreRead(text: String, month: Int, dayOfMonth: Int, year: Int) throws {
        let items = NativeCaptureParser.parse(try input(text)).items
        #expect(items.count == 1)
        #expect(items.first?.date == (try day(month, dayOfMonth, year: year)))
        #expect(items.first?.name == "قهوة")
    }

    @Test(arguments: [
        "قهوة 25 ريال و50 هللة", "قهوة 25 ريال ونصف",
        "5 آلاف و 200 ريال", "3 آلاف وخمسمائة ريال", "2 مليون ونصف", "قهوة 50 هللة",
        "الإجمالي ١،٢٥٠ ريال",
    ])
    func unclearAmountsGiveNoAmount(text: String) throws {
        #expect(NativeCaptureParser.parse(try input(text)).items.allSatisfy { $0.amount == nil }, "\(text)")
    }

    @Test func threeDecimalsWithAFullStopStayUnclear() throws {
        let result = NativeCaptureParser.parse(try input("قهوة 12.500 د.ك", locale: "ar_KW"))
        #expect(result.items.allSatisfy { $0.amount == nil })
    }

    @Test func lunchAndPhoneCreditStayExpenses() throws {
        #expect(NativeCaptureParser.parse(try input("غدا 25 ريال")).items.first?.date == (try day()))
        let credit = NativeCaptureParser.parse(try input("شحن رصيد 50 ريال"))
        #expect(credit.items.first?.amount == (try ExactDecimal("50")))
    }

    @Test func repeatsIncomeCategoriesAndListsAreRead() throws {
        let rent = try #require(
            NativeCaptureParser.parse(try input("دفعت الإيجار 3000 ريال كل شهر", categories: ["إيجار"])).items.first)
        #expect(rent.repeatRule == .monthly)
        #expect(rent.categoryHint == "إيجار")
        #expect(rent.name == "الإيجار")
        #expect(NativeCaptureParser.parse(try input("استلمت الراتب 9000 ريال")).items.first?.kind == .income)
        #expect(NativeCaptureParser.parse(try input("قهوة 10 ريال، خبز 5 ريال ثم حليب 8 ريال")).items.count == 3)
    }
}
