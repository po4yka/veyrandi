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

    // MARK: The provider text, not a `Double`

    /// 17 significant digits: a `Double` gives 0.12345678901234568.
    private static let long = "0.12345678901234567"

    private func body(_ cost: String) -> String {
        #"{"id":"g","note":"a \"usage\": {\"cost\": 1}","choices":[{"message":{"content":"{}"},"#
            + #""finish_reason":"stop","usage":{"cost":9}}],"usage" : {"prompt_tokens":3, "cost" : \#(cost) }}"#
    }

    @Test(arguments: [long, "0.07", "1.5e-7", "12"])
    func aWholeResponseKeepsTheCostTextOfTheProvider(cost: String) throws {
        let response = SecureHTTPResponse(status: 200, data: Data(body(cost).utf8))
        let parsed = try OpenRouterChatAdapter(requested: nil).parseGeneration(response)
        #expect(parsed.usage?.reportedCostUSD == cost)
        #expect(parsed.usage?.inputTokens == 3)
    }

    @Test func aStreamedResponseKeepsTheCostTextOfTheProvider() throws {
        var stream = NativeAIEventStream()
        let chunk = #"{"choices":[{"delta":{"content":"{}"},"finish_reason":"stop"}],"usage":{"cost":\#(Self.long)}}"#
        let events = stream.append(Data("data: \(chunk)\n\ndata: [DONE]\n\n".utf8))
        let adapter = OpenRouterChatAdapter(requested: nil)
        let parsed = try adapter.parseGeneration(body: adapter.streamResponse(events, text: "{}"), headers: [:])
        #expect(parsed.usage?.reportedCostUSD == Self.long)
    }

    @Test func aResponseThatReportsNoUsageHasNoUsage() throws {
        let body = #"{"id":"g","choices":[{"message":{"content":"{}"},"finish_reason":"stop"}]}"#
        let parsed = try OpenRouterChatAdapter(requested: nil).parseGeneration(
            SecureHTTPResponse(status: 200, data: Data(body.utf8)))
        #expect(parsed.usage == nil)
    }

    @Test func aCostThatIsNotANumberIsNotRead() {
        #expect(NativeAIJSON.numberText(in: Data(#"{"usage":{"cost":true}}"#.utf8), path: ["usage", "cost"]) == nil)
        #expect(NativeAIJSON.numberText(in: Data(#"{"usage":[1],"cost":2}"#.utf8), path: ["usage", "cost"]) == nil)
        #expect(NativeAIJSON.numberText(in: Data(#"{"a":{"usage":{"cost":2}}}"#.utf8), path: ["usage", "cost"]) == nil)
    }
}
