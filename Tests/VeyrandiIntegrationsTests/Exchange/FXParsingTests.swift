import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

@testable import VeyrandiIntegrations

struct FXParsingTests {
    private func context(_ source: FXSource) throws -> FXNormalization {
        FXNormalization(source: source, query: try FXQuery(source: source), retrievedAt: Date(timeIntervalSince1970: 0))
    }

    @Test func csvOverTheSharedLimitIsTooLarge() {
        let oversized = Data(repeating: UInt8(ascii: "a"), count: 4_000_001)
        #expect(throws: FXError.responseTooLarge) { try FXCSV.parse(oversized, source: .federalReserve) }
    }

    @Test func jsonOverTheSharedLimitIsTooLarge() {
        let oversized = Data(repeating: UInt8(ascii: " "), count: 4_000_001)
        #expect(throws: FXError.responseTooLarge) { _ = try FXJSONParser(data: oversized, source: .nbg) }
    }

    @Test func xmlOfAnotherSourceUsesTheStandardLimit() throws {
        let oversized = Data(repeating: UInt8(ascii: " "), count: 4_000_001)
        #expect(throws: FXError.responseTooLarge) { try FXXMLRates(context: context(.cbr)).decode(oversized) }
    }

    @Test func ecbXMLAcceptsTheLargerLimit() throws {
        let large = Data(repeating: UInt8(ascii: " "), count: 4_000_001)
        #expect(throws: FXError.invalidResponse) { try FXXMLRates(context: context(.ecb)).decode(large) }
        let tooLarge = Data(repeating: UInt8(ascii: " "), count: 32_000_001)
        #expect(throws: FXError.responseTooLarge) { try FXXMLRates(context: context(.ecb)).decode(tooLarge) }
    }

    @Test func limitIsDefinedOncePerSource() {
        for source in FXSource.allCases {
            #expect(FXResponseLimit.bytes(for: source) == (source == .ecb ? 32_000_000 : 4_000_000))
        }
    }

    @Test(arguments: [(FXSource.nbg, 4_000_001), (.ecb, 32_000_001)])
    func clientRejectsResponsesOverTheSourceLimit(_ source: FXSource, _ size: Int) async throws {
        let client = FXProviderClient(
            source: source,
            dependencies: FXDependencies(transport: FXFixtureTransport(String(repeating: " ", count: size))),
            options: try FXProviderOptions())
        await #expect(throws: FXError.responseTooLarge) { try await client.fetch(FXQuery(source: source)) }
    }

    @Test func clientAcceptsAnEcbResponseOverTheStandardLimit() async throws {
        let client = FXProviderClient(
            source: .ecb,
            dependencies: FXDependencies(transport: FXFixtureTransport(String(repeating: " ", count: 4_000_001))),
            options: try FXProviderOptions())
        await #expect(throws: FXError.invalidResponse) { try await client.fetch(FXQuery(source: .ecb)) }
    }

    @Test func csvFieldLimitIsEnforcedInLinearTime() {
        let line = Data(String(repeating: "\u{E9}", count: 200_000).utf8)
        let clock = ContinuousClock()
        let elapsed = clock.measure {
            #expect(throws: FXError.resourceLimit) { try FXCSV.parse(line, source: .federalReserve) }
        }
        #expect(elapsed < .seconds(2))
    }

    @Test func csvParsesQuotesNewlinesAndRowEndings() throws {
        let text = "a,\"b,\"\"c\"\"\nd\",e\r\nf,g\n\"\u{E9}\",\u{44F}"
        let rows = try FXCSV.parse(Data(text.utf8), source: .federalReserve)
        #expect(rows == [["a", "b,\"c\"\nd", "e"], ["f", "g"], ["\u{E9}", "\u{44F}"]])
    }

    @Test func csvAllowsAFieldAtTheLimit() throws {
        let rows = try FXCSV.parse(Data(String(repeating: "x", count: 100_000).utf8), source: .federalReserve)
        #expect(rows.first?.first?.count == 100_000)
        #expect(throws: FXError.resourceLimit) {
            try FXCSV.parse(Data(String(repeating: "x", count: 100_001).utf8), source: .federalReserve)
        }
    }

    // MARK: Strict numeric and date text (F192)

    @Test func decimalCommaIsOnlyReadForCBR() throws {
        let cbr = try context(.cbr).quote(base: "USD", code: "RUB", value: "80,5000")
        #expect(cbr?.value == (try ExactDecimal("80.5")))
        #expect(throws: (any Error).self) { try context(.nbg).quote(base: "USD", code: "GEL", value: "1,234") }
    }

    @Test(arguments: ["1,2,3", "1,234,5", ",5", "5,", "1,2e1"])
    func malformedCommaFailsForCBR(_ value: String) throws {
        #expect(throws: (any Error).self) { try context(.cbr).quote(base: "USD", code: "RUB", value: value) }
    }

    @Test(arguments: ["1-2e1", "--1e1", "1e+", "1e1e1", "0x1p3", "e5", "1.e2", "1e2.5"])
    func malformedExponentTextFails(_ text: String) {
        #expect(throws: (any Error).self) { try FXNumeric.decimal(text) }
    }

    @Test(arguments: [("1e2", "100"), ("-1.5E-3", "-0.0015"), ("2.5e+1", "25"), ("12", "12"), ("0.25", "0.25")])
    func validDecimalTextIsExact(_ text: String, _ expected: String) throws {
        #expect(try FXNumeric.decimal(text) == (try ExactDecimal(expected)))
    }

    @Test(arguments: ["1-2e1", "--1e1", "1e+", "1e1e1", "0x1.0p31", "-5", "1e9", "1790985600e0", " 1790985600"])
    func malformedTimestampTextFails(_ text: String) throws {
        #expect(throws: FXError.invalidResponse) { try context(.openExchangeRates).stamp(.text(text)) }
    }

    @Test(arguments: ["1790985600", "1790985600.5"])
    func plainTimestampTextIsAccepted(_ text: String) throws {
        _ = try context(.openExchangeRates).stamp(.number(text))
    }

    @Test(arguments: ["2026-10-03Tgarbage", "2026-10-03T", "2026-10-03T25", "2026-10-03T00:00:00Zjunk", "2026-10-03\n"])
    func malformedDateTextFails(_ text: String) {
        #expect(throws: FXError.invalidResponse) { try FXDateText.parse(text) }
    }

    @Test(arguments: [
        "2026-10-03", "2026-10-03T00:00:00.000Z", "2026-10-03T10:00+04:00", "2026-10-03T10:00:05-0330",
        "2026-10-03T10:00",
    ])
    func validDateTextKeepsTheWrittenDay(_ text: String) throws {
        #expect(try FXDateText.parse(text) == (try FinancialDate(year: 2026, month: 10, day: 3)))
    }

    // MARK: JSON parser limits and grammar (F198)

    private func parseJSON(_ text: String) throws -> FXJSON {
        var parser = try FXJSONParser(data: Data(text.utf8), source: .nbg)
        return try parser.parse()
    }

    /// `depth` arrays around one number.
    private func nested(_ depth: Int) -> String {
        String(repeating: "[", count: depth) + "1" + String(repeating: "]", count: depth)
    }

    @Test func jsonAcceptsSixteenLevelsOfNesting() throws {
        _ = try parseJSON(nested(16))
    }

    @Test func jsonRejectsSeventeenLevelsOfNesting() {
        #expect(throws: FXError.resourceLimit) { try parseJSON(nested(17)) }
    }

    @Test func jsonAcceptsOneHundredThousandNodes() throws {
        // One array node and 99,999 number nodes.
        let text = "[" + Array(repeating: "1", count: 99_999).joined(separator: ",") + "]"
        let root = try parseJSON(text)
        #expect(try root.array.count == 99_999)
    }

    @Test func jsonRejectsMoreThanOneHundredThousandNodes() {
        let text = "[" + Array(repeating: "1", count: 100_000).joined(separator: ",") + "]"
        #expect(throws: FXError.resourceLimit) { try parseJSON(text) }
    }

    @Test(arguments: [
        "{} x", "[1] [2]", "1 2", "[1,]", "{\"a\":1,}", "[1 2]", "{\"a\" 1}", "{a:1}", "", "   ", "[", "{\"a\":",
        "tru", "nul", "'a'",
    ])
    func jsonRejectsMalformedGrammar(_ text: String) {
        #expect(throws: FXError.invalidResponse) { try parseJSON(text) }
    }

    @Test(arguments: [#""\x""#, #""\u12""#, #""\u00zz""#, #""\""#, #""abc"#, "\"line\nbreak\"", "\"tab\there\""])
    func jsonRejectsInvalidStrings(_ text: String) {
        #expect(throws: FXError.invalidResponse) { try parseJSON(text) }
    }

    @Test func jsonKeepsEscapedUnicodeIncludingNul() throws {
        #expect(try parseJSON(#""\u0000""#).text == "\u{0}")
        #expect(try parseJSON(#""\u00e9\n\"""#).text == "\u{E9}\n\"")
        #expect(try parseJSON(#""\ud83d\ude00""#).text == "\u{1F600}")
    }

    @Test(arguments: ["01", "-01", "00", "1.", ".5", "-", "+1", "1e", "1e+", "0x10", "1.2.3", "--1"])
    func jsonRejectsMalformedNumbers(_ text: String) {
        #expect(throws: FXError.invalidResponse) { try parseJSON(text) }
    }

    @Test(arguments: ["0", "-0", "10", "1.5", "-0.25", "1e5", "1E-5", "2.5e+3", "123456789012345678901234567890"])
    func jsonKeepsValidNumberTextExactly(_ text: String) throws {
        guard case .number(let kept) = try parseJSON(text) else {
            Issue.record("not a number")
            return
        }
        #expect(kept == text)
    }

    @Test func jsonRejectsDuplicateKeysAtAnyDepth() {
        #expect(throws: FXError.invalidResponse) { try parseJSON(#"{"a":1,"a":2}"#) }
        #expect(throws: FXError.invalidResponse) { try parseJSON(#"{"o":{"a":1,"a":2}}"#) }
        #expect(throws: FXError.invalidResponse) { try parseJSON(#"[{"a":1,"a":2}]"#) }
    }

    @Test func jsonAcceptsLiteralsAndSurroundingWhitespace() throws {
        let root = try parseJSON(" \n\t{\"a\": true, \"b\": false, \"c\": null, \"d\": [ ] }\r\n")
        #expect(root["a"]?.bool == true)
        #expect(root["b"]?.bool == false)
        #expect(try root["c"]?.textOrNil == nil)
        #expect(try root.required("d").array.isEmpty)
    }

    // MARK: XML entity markers and CSV quotes (F198)

    private func xml(_ text: String, _ encoding: String.Encoding) -> Data {
        text.data(using: encoding) ?? Data()
    }

    @Test(arguments: [String.Encoding.utf8, .utf16LittleEndian, .utf16BigEndian])
    func xmlDoctypeAndEntityMarkersFailInEveryEncoding(_ encoding: String.Encoding) throws {
        let entity = "<!DOCTYPE ValCurs [<!ENTITY a \"b\">]><ValCurs Date=\"03.10.2026\"></ValCurs>"
        #expect(throws: FXError.invalidResponse) {
            try FXXMLRates(context: context(.cbr)).decode(xml(entity, encoding))
        }
        let bare = "<!ENTITY a \"b\"><ValCurs Date=\"03.10.2026\"></ValCurs>"
        #expect(throws: FXError.invalidResponse) { try FXXMLRates(context: context(.cbr)).decode(xml(bare, encoding)) }
    }

    @Test func xmlWithoutADateFails() {
        let text = "<ValCurs><Valute><CharCode>USD</CharCode><Nominal>1</Nominal><Value>80,0</Value></Valute></ValCurs>"
        #expect(throws: FXError.invalidResponse) { try FXXMLRates(context: context(.cbr)).decode(Data(text.utf8)) }
    }

    @Test func xmlWithAnIncompleteValuteFails() {
        let text = "<ValCurs Date=\"03.10.2026\"><Valute><CharCode>USD</CharCode><Value>80,0</Value></Valute></ValCurs>"
        #expect(throws: FXError.invalidResponse) { try FXXMLRates(context: context(.cbr)).decode(Data(text.utf8)) }
    }

    @Test func csvWithAnUnterminatedQuoteFails() {
        #expect(throws: FXError.invalidResponse) { try FXCSV.parse(Data("a,\"b,c\n".utf8), source: .federalReserve) }
    }

    @Test func csvWithInvalidUTF8Fails() {
        #expect(throws: FXError.invalidResponse) {
            try FXCSV.parse(Data([0x61, 0x2C, 0xFF, 0xFE]), source: .federalReserve)
        }
    }

    @Test func csvKeepsEmptyCellsAndDropsTheFinalNewline() throws {
        let rows = try FXCSV.parse(Data("a,,c\n,,\n".utf8), source: .federalReserve)
        #expect(rows == [["a", "", "c"], ["", "", ""]])
        #expect(try FXCSV.parse(Data(), source: .federalReserve).isEmpty)
    }

    // MARK: Date and numeric corners (F198)

    @Test(arguments: ["2026-02-30", "2026-13-01", "2026-00-10", "2026-10-00", "2026-10-32"])
    func impossibleCalendarDaysFail(_ text: String) {
        #expect(throws: (any Error).self) { try FXDateText.parse(text) }
    }

    @Test(arguments: ["2026-10-3", "26-10-03", "2026/10/03", "20261003", " 2026-10-03", "2026-10-03 "])
    func wrongDateShapesFail(_ text: String) {
        #expect(throws: FXError.invalidResponse) { try FXDateText.parse(text) }
    }

    @Test func leapDayIsOnlyValidInALeapYear() throws {
        #expect(try FXDateText.parse("2028-02-29") == (try FinancialDate(year: 2028, month: 2, day: 29)))
        #expect(throws: (any Error).self) { try FXDateText.parse("2027-02-29") }
    }

    @Test func exponentsBeyondTheBoundFail() throws {
        #expect(try FXNumeric.decimal("1e20") == (try ExactDecimal("100000000000000000000")))
        #expect(throws: FXError.invalidResponse) { try FXNumeric.decimal("1e129") }
        #expect(throws: FXError.invalidResponse) { try FXNumeric.decimal("1e-129") }
    }

    @Test(arguments: [("1.5e1", "15"), ("0.5e1", "5"), ("25e-1", "2.5"), ("1e-3", "0.001"), ("-0.5e-1", "-0.05")])
    func exponentShiftsTheDecimalPointExactly(_ text: String, _ expected: String) throws {
        #expect(try FXNumeric.decimal(text) == (try ExactDecimal(expected)))
    }

    @Test func decimalCommaNeverAppliesToOtherSources() throws {
        #expect(throws: (any Error).self) { try FXNumeric.decimal("80,5") }
        #expect(try FXNumeric.decimal("80,5", decimalComma: true) == (try ExactDecimal("80.5")))
        #expect(try FXNumeric.decimal("80.5", decimalComma: true) == (try ExactDecimal("80.5")))
    }
}
