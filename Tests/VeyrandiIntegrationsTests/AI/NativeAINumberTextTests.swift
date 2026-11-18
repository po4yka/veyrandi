import Foundation
import Testing
import VeyrandiApplication

@testable import VeyrandiIntegrations

struct NativeAINumberTextTests {
    private func cost(_ json: String) throws -> String? {
        let object = try JSONSerialization.jsonObject(with: Data(#"{"cost":\#(json)}"#.utf8)) as? [String: Any]
        return OpenRouterChatAdapter.text(object?["cost"])
    }

    /// A reported charge is exact decimal text. These values got extra digits from the 16-digit number text.
    @Test(arguments: ["0.07", "9.95", "8.2e-06", "0.0000666", "0.000357", "0.1", "12", "0"])
    func aReportedCostKeepsItsDecimalValue(text: String) throws {
        let posix = Locale(identifier: "en_US_POSIX")
        let read = try #require(try cost(text))
        #expect(Decimal(string: read, locale: posix) == Decimal(string: text, locale: posix))
    }

    @Test func aCostAsTextStaysAsItIs() throws {
        #expect(try cost(#""0.07""#) == "0.07")
        #expect(try cost("null") == nil)
    }
}
