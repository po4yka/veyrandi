import Testing
import VeyrandiApplication
import VeyrandiCore

private func day(_ month: Int = 9, _ day: Int = 24) throws -> FinancialDate {
    try FinancialDate(year: 2026, month: month, day: day)
}

private func input(
    _ text: String, _ source: NativeCaptureSource = .text, categories: [String] = [], locale: String = "en_US"
) throws -> NativeCaptureInput {
    try NativeCaptureInput(
        source: source, text: text, today: day(), localeIdentifier: locale, categoryNames: categories)
}

private func decimal(_ text: String) throws -> ExactDecimal { try ExactDecimal(text) }

struct NativeCaptureParserTests {
    @Test(arguments: [
        ("rent 700 every month", NativeCaptureRepeat.monthly), ("rent 700/month", .monthly),
        ("аренда 700 каждый месяц", .monthly), ("gym 30 weekly", .weekly), ("уборка 30 еженедельно", .weekly),
        ("insurance 400 every year", .yearly), ("страховка 400 ежегодно", .yearly), ("rent 700 regularly", .unclear),
    ])
    func repeatWordsBecomeARuleAndLeaveTheNameAndAmount(text: String, rule: NativeCaptureRepeat) throws {
        let item = try #require(NativeCaptureParser.parse(try input(text)).items.first)
        #expect(item.repeatRule == rule)
        #expect(item.issues == (rule == .yearly ? [.repeats, .assumedDate] : [.repeats]))
        #expect(item.quote == text)
        #expect(item.amount != nil)
        #expect(item.name.split(separator: " ").count == 1, "\(item.name)")
    }

    @Test func aYearlyRepeatWithNoDateIsAssumedOnTheLastDayOfTheYearAndMarked() throws {
        let undated = try #require(NativeCaptureParser.parse(try input("insurance 400 every year")).items.first)
        #expect(undated.date == (try day(12, 31)))
        #expect(undated.issues.contains(.assumedDate))
        let dated = try #require(NativeCaptureParser.parse(try input("insurance 400 every year tomorrow")).items.first)
        #expect(dated.date == (try day(9, 25)))
        #expect(!dated.issues.contains(.assumedDate))
        let monthly = try #require(NativeCaptureParser.parse(try input("rent 700 every month")).items.first)
        #expect(monthly.date == (try day()))
    }

    @Test func aWordThatOnlyContainsARepeatIsNotARepeat() throws {
        let item = try #require(NativeCaptureParser.parse(try input("monthlyfee 5")).items.first)
        #expect(item.repeatRule == nil)
    }

    @Test func tomorrowAndTheDayBeforeYesterdayAreRead() throws {
        let future = try #require(NativeCaptureParser.parse(try input("taxi 9 tomorrow")).items.first)
        #expect(future.date == (try day(9, 25)))
        #expect(future.issues == [.futureDate])
        #expect(future.name == "taxi")
        let russian = try #require(NativeCaptureParser.parse(try input("такси 9 завтра")).items.first)
        #expect(russian.date == (try day(9, 25)))
        let past = try #require(NativeCaptureParser.parse(try input("taxi 9 day before yesterday")).items.first)
        #expect(past.date == (try day(9, 22)))
        #expect(past.issues.isEmpty)
        #expect(past.name == "taxi")
        let russianPast = try #require(NativeCaptureParser.parse(try input("такси 9 позавчера")).items.first)
        #expect(russianPast.date == (try day(9, 22)))
    }

    @Test func sentenceGivesOneCardPerItemWithExactAmounts() throws {
        let result = NativeCaptureParser.parse(try input("coffee 4.50, lunch 12"))
        #expect(result.items.map(\.name) == ["coffee", "lunch"])
        #expect(try result.items.map(\.amount) == [decimal("4.50"), decimal("12")])
        let today = try day()
        #expect(result.items.allSatisfy { $0.kind == .expense && $0.date == today && $0.issues.isEmpty })
        #expect(result.items.map(\.quote) == ["coffee 4.50", "lunch 12"])
        #expect(result.notUnderstood.isEmpty)
    }

    @Test func russianSentenceReadsDecimalCommaAndYesterday() throws {
        let result = NativeCaptureParser.parse(try input("кофе 4,50, обед 12 вчера"))
        #expect(result.items.map(\.name) == ["кофе", "обед"])
        #expect(try result.items.map(\.amount) == [decimal("4.50"), decimal("12")])
        #expect(result.items[1].date == (try FinancialDate(year: 2026, month: 9, day: 23)))
    }

    @Test func incomeWithCodeAndGroupingIsIncome() throws {
        let item = try #require(NativeCaptureParser.parse(try input("salary 2,400.00 EUR")).items.first)
        #expect(item.kind == .income)
        #expect(item.amount == (try decimal("2400.00")))
        #expect(item.currencyCode == "EUR")
        #expect(item.name == "salary")
    }

    @Test func symbolBeforeTheAmountIsACurrencyCandidate() throws {
        let item = try #require(NativeCaptureParser.parse(try input("taxi $12.30")).items.first)
        #expect(item.currencyCode == "USD")
        #expect(item.amount == (try decimal("12.30")))
        #expect(item.name == "taxi")
    }

    @Test func severalAmountsNeedADecisionAndGiveNoAmount() throws {
        let item = try #require(NativeCaptureParser.parse(try input("lunch 12 or 15")).items.first)
        #expect(item.amount == nil)
        #expect(item.issues == [.severalAmounts])
    }

    @Test func passageWithoutAmountIsNotUnderstood() throws {
        let result = NativeCaptureParser.parse(try input("coffee 4.50; the parking thing"))
        #expect(result.items.count == 1)
        #expect(result.notUnderstood == ["the parking thing"])
    }

    @Test func dateDigitsAreNotAmounts() throws {
        let item = try #require(NativeCaptureParser.parse(try input("taxi 12 on 12.10.2026")).items.first)
        #expect(item.amount == (try decimal("12")))
        #expect(item.date == (try FinancialDate(year: 2026, month: 10, day: 12)))
        #expect(item.name == "taxi")
    }

    @Test func categoryNameInThePassageIsAHint() throws {
        let item = try #require(
            NativeCaptureParser.parse(try input("groceries 30", categories: ["Travel", "Groceries"])).items.first)
        #expect(item.categoryHint == "Groceries")
    }

    @Test(
        arguments: [
            ("1,234.56", "1234.56"), ("1.234,56", "1234.56"), ("4,50", "4.50"), ("1 234", "1234"),
            ("1,234", "1234"), ("12", "12"), ("0.5", "0.5"), ("1.234.567", "1234567"),
        ])
    func localizedNumbersReadExactly(token: String, canonical: String) throws {
        let amounts = NativeCaptureParser.parse(try input("item \(token)")).items.first?.amount
        #expect(amounts == (try decimal(canonical)))
    }

    @Test(arguments: ["1.234.56", "1,2,3", "12,34.567"])
    func ambiguousNumbersGiveNoAmount(token: String) throws {
        let result = NativeCaptureParser.parse(try input("item \(token)"))
        #expect(result.items.first?.amount == nil)
    }

    @Test func emptyAndLongInputAreRefused() {
        #expect(throws: NativeCaptureFailure.empty) { try input("   ") }
        #expect(throws: NativeCaptureFailure.tooLong) { try input(String(repeating: "a", count: 601)) }
    }

    @Test func heardMarksCoverAmountsAndDateWords() {
        let text = "Coffee 4.00 today, lunch"
        let marks = NativeCaptureParser.heardRanges(in: text).map { String(text[$0]) }
        #expect(marks == ["4.00", "today"])
        #expect(NativeCaptureParser.heardAmountCount(in: text) == 1)
    }
}

struct NativeCaptureCurrencyAndAmbiguityTests {
    @Test(
        arguments: [
            ("USD 20 taxi", "USD"), ("hotel 100 CHF", "CHF"), ("ramen ¥1000", NativeCaptureParser.unknownCurrencyCode),
            ("bread 50 zł", "PLN"), ("tea 200 kr", NativeCaptureParser.unknownCurrencyCode),
        ])
    func currencyNextToTheAmountIsRead(text: String, code: String) throws {
        let item = try #require(NativeCaptureParser.parse(try input(text)).items.first)
        #expect(item.currencyCode == code)
    }

    @Test(arguments: ["tip 12.5%", "apples 4.50/kg"])
    func percentAndUnitPricesAreNotAmounts(text: String) throws {
        #expect(NativeCaptureParser.parse(try input(text)).items.isEmpty)
    }

    @Test func oneDecimalSeparatorBeforeThreeDigitsIsAmbiguous() throws {
        let russian = NativeCaptureParser.parse(try input("кофе 4,500", locale: "ru_RU"))
        #expect(russian.items.first?.amount == nil)
        let english = NativeCaptureParser.parse(try input("rent 4,500"))
        #expect(english.items.first?.amount == (try decimal("4500")))
    }

    @Test func spokenNumbersAreNotGroupedBySpaces() throws {
        let item = try #require(NativeCaptureParser.parse(try input("taxi 15 200", .voice)).items.first)
        #expect(item.amount == nil)
        #expect(item.issues == [.severalAmounts])
    }

    @Test func slashDateFollowsTheLocale() throws {
        let american = NativeCaptureParser.parse(try input("Shop\n03/04/2026\nTotal 5.00", .receipt))
        #expect(american.items.first?.date == (try day(3, 4)))
        let russian = NativeCaptureParser.parse(try input("Shop\n03/04/2026\nTotal 5.00", .receipt, locale: "ru_RU"))
        #expect(russian.items.first?.date == (try day(4, 3)))
    }
}

struct NativeCaptureDocumentParserTests {
    @Test func receiptGivesMerchantTotalAndDay() throws {
        let text = "Corner Cafe\n12.09.2026\nBread 3.10\nMilk 2.49\nTOTAL EUR 5.59"
        let item = try #require(NativeCaptureParser.parse(try input(text, .receipt)).items.first)
        #expect(item.name == "Corner Cafe")
        #expect(item.amount == (try decimal("5.59")))
        #expect(item.date == (try FinancialDate(year: 2026, month: 9, day: 12)))
        #expect(item.issues.isEmpty)
        #expect(item.currencyCode == "EUR")
        #expect(item.quote == "TOTAL EUR 5.59")
    }

    @Test func russianReceiptReadsCommaAndRuble() throws {
        let text = "Магазин у дома\n12 октября 2026\nКофе 240,50\nИТОГО 329,50 ₽"
        let item = try #require(NativeCaptureParser.parse(try input(text, .receipt)).items.first)
        #expect(item.amount == (try decimal("329.50")))
        #expect(item.currencyCode == "RUB")
        #expect(item.date == (try FinancialDate(year: 2026, month: 10, day: 12)))
        #expect(item.name == "Магазин у дома")
    }

    @Test func severalTotalsTakeTheLargestAndNeedADecision() throws {
        let text = "Shop\n01.09.2026\nSubtotal 10.00\nTotal 12.00\nTotal 11.00"
        let item = try #require(NativeCaptureParser.parse(try input(text, .receipt)).items.first)
        #expect(item.amount == (try decimal("12.00")))
        #expect(item.issues == [.severalAmounts])
    }

    @Test func invoiceWithoutDateNeedsADecision() throws {
        let text = "Power Co\nInvoice 5521\nAmount due\n84.20"
        let item = try #require(NativeCaptureParser.parse(try input(text, .document)).items.first)
        #expect(item.amount == (try decimal("84.20")))
        #expect(item.date == nil)
        #expect(item.issues == [.missingDate, .invoice])
    }

    @Test func documentWithoutTotalHasNoAmount() throws {
        let text = "Shop\n01.09.2026\nBread 3.10\nMilk 2.49"
        let item = try #require(NativeCaptureParser.parse(try input(text, .receipt)).items.first)
        #expect(item.amount == nil)
        #expect(item.issues == [.missingAmount])
    }

    @Test func aStatementFileGivesOneDraftForEachRow() throws {
        let text = """
            Main account
            Opening balance 500.00
            20.09.2026 Fuel station 41.50
            21.09.2026 Bakery 6.80
            22.09.2026 Bookshop 23.90
            Gym 35.00
            Closing balance 392.80
            """
        let result = NativeCaptureParser.parse(try input(text, .document, locale: "en_GB"))
        #expect(result.items.map(\.name) == ["Fuel station", "Bakery", "Bookshop", "Gym"])
        #expect(
            try result.items.map(\.amount)
                == [decimal("41.50"), decimal("6.80"), decimal("23.90"), decimal("35.00")])
        #expect(try result.items.map(\.date) == [day(9, 20), day(9, 21), day(9, 22), nil])
        #expect(result.items.map(\.issues) == [[], [], [], [.missingDate]], "An undated row asks for its date")
        #expect(result.items.first?.quote == "20.09.2026 Fuel station 41.50")
    }

    @Test func aDocumentWithOneDatedRowStaysOneDraft() throws {
        let text = "Shop\n20.09.2026 Bread 3.10\nTotal 3.10"
        #expect(NativeCaptureParser.parse(try input(text, .document)).items.count == 1)
        #expect(NativeCaptureParser.parse(try input(text, .receipt)).items.count == 1)
    }
}

struct NativeCaptureChineseTests {
    @Test(arguments: [
        ("午餐120元", "午餐", "120", "TWD"), ("午餐１２０元", "午餐", "120", "TWD"), ("咖啡NT$80", "咖啡", "80", "TWD"),
        ("機票HK$1,200", "機票", "1200", "HKD"), ("晚餐花了350塊", "晚餐", "350", "TWD"),
        ("房租1.5萬", "房租", "15000", nil), ("車款3萬5000元", "車款", "35000", "TWD"),
        ("美金30訂閱", "訂閱", "30", "USD"),
    ])
    func amountsWithoutSpaces(text: String, name: String, amount: String, currency: String?) throws {
        let item = try #require(NativeCaptureParser.parse(try input(text, locale: "zh_TW")).items.first)
        #expect(item.name == name)
        #expect(item.amount == (try decimal(amount)))
        #expect(item.currencyCode == currency)
    }

    @Test(arguments: [
        ("2026年9月3日午餐120元", 9, 3), ("民國115年9月3日午餐120元", 9, 3), ("115/09/03 午餐120元", 9, 3),
        ("9月3號午餐120元", 9, 3), ("昨天午餐120元", 9, 23), ("前天午餐120元", 9, 22),
    ])
    func dates(text: String, month: Int, dayOfMonth: Int) throws {
        let item = try #require(NativeCaptureParser.parse(try input(text, locale: "zh_TW")).items.first)
        #expect(item.date == (try day(month, dayOfMonth)))
        #expect(item.amount == (try decimal("120")))
        #expect(item.name == "午餐")
    }

    @Test func punctuationSplitsEntriesAndWordsMarkIncomeAndRepeats() throws {
        let items = NativeCaptureParser.parse(try input("薪水50000元，房租每月15000元。", locale: "zh_TW")).items
        #expect(items.map(\.kind) == [.income, .expense])
        #expect(items.map(\.repeatRule) == [nil, .monthly])
    }

    @Test func aReceiptTotalIsFoundByItsWord() throws {
        let item = try #require(
            NativeCaptureParser.parse(try input("好咖啡\n2杯 拿鐵 180\n總計：180元", .receipt, locale: "zh_TW")).items.first)
        #expect(item.name == "好咖啡")
        #expect(item.amount == (try decimal("180")))
    }
}
