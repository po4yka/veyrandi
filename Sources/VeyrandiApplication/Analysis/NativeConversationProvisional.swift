import Foundation

/// The sentences of a streamed answer before the check. They show as provisional text: an amount shows only
/// after financial validation, so each value token shows as a placeholder.
public enum NativeConversationProvisional {
    /// The mark that stands for an amount until the answer is checked.
    public static let placeholder = "…"

    /// The complete sentence objects of an unfinished JSON reply `{"sentences":[{...},{...`, in order. An object
    /// counts only when its closing brace has arrived; the open last object waits.
    public static func partialReply(_ text: String) -> [NativeConversationReply.Sentence] {
        guard let key = text.range(of: #""sentences""#),
            let open = text[key.upperBound...].firstIndex(of: "[")
        else { return [] }
        var scanner = NativeJSONObjectScanner()
        var sentences: [NativeConversationReply.Sentence] = []
        var index = text.index(after: open)
        while index < text.endIndex {
            switch scanner.step(text[index], at: index) {
            case .object(let start):
                guard let sentence = decode(text[start...index]) else { return sentences }
                sentences.append(sentence)
            case .arrayEnd: return sentences
            case .none: break
            }
            index = text.index(after: index)
        }
        return sentences
    }

    private static func decode(_ object: Substring) -> NativeConversationReply.Sentence? {
        guard let value = try? JSONSerialization.jsonObject(with: Data(object.utf8)) as? [String: Any],
            let text = value["text"] as? String
        else { return nil }
        return .init(text: text, evidence: value["evidence"] as? [String] ?? [])
    }
}

/// Finds the top-level objects of a JSON array one character at a time; braces inside strings do not count.
private struct NativeJSONObjectScanner {
    enum Event { case object(start: String.Index), arrayEnd }
    private var depth = 0
    private var inString = false
    private var escaped = false
    private var start: String.Index?

    mutating func step(_ character: Character, at index: String.Index) -> Event? {
        if inString {
            readString(character)
            return nil
        }
        switch character {
        case "\"": inString = true
        case "{":
            if depth == 0 { start = index }
            depth += 1
        case "}":
            depth -= 1
            if depth == 0, let first = start {
                start = nil
                return .object(start: first)
            }
        case "]" where depth == 0: return .arrayEnd
        default: break
        }
        return nil
    }

    private mutating func readString(_ character: Character) {
        if escaped {
            escaped = false
        } else if character == "\\" {
            escaped = true
        } else if character == "\"" {
            inString = false
        }
    }
}

/// Sends a provisional step only when its text changed.
actor NativeProvisionalSteps {
    private let prepared: NativeAnalysisPrepared
    private let send: @Sendable ([String]) async -> Void
    private var last: [String] = []

    init(prepared: NativeAnalysisPrepared, send: @escaping @Sendable ([String]) async -> Void) {
        self.prepared = prepared; self.send = send
    }

    func offer(_ raw: [NativeConversationReply.Sentence]) async {
        let shown = prepared.provisional(raw)
        guard shown != last else { return }
        last = shown
        await send(shown)
    }
}

public extension NativeAnalysisPrepared {
    /// The provisional text of streamed sentences, in order. Each sentence passes the same amount check as the
    /// final answer; the first sentence that fails it ends the provisional text, so nothing unchecked shows.
    func provisional(_ raw: [NativeConversationReply.Sentence]) -> [String] {
        let checker = NativeConversationAmountCheck(
            values: conversationValues, context: conversation, window: spending.window)
        var shown: [String] = []
        for sentence in raw.prefix(24) {
            guard let checked = try? checker.sentence(sentence) else { break }
            shown.append(
                checked.parts.map {
                    switch $0 {
                    case .text(let text): text
                    case .amount: NativeConversationProvisional.placeholder
                    }
                }.joined())
        }
        return shown
    }
}
