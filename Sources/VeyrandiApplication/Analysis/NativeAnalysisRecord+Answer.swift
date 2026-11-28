public import Foundation
public import VeyrandiCore

public extension NativeAnalysisRecord {
    var answer: NativeConversationAnswer? {
        guard state == .validated, let reply = selection?.reply else { return nil }
        do {
            return try prepared.answer(reply)
        } catch {
            NativeFailureLog.record("conversation answer rebuild", error)
            return nil
        }
    }
}
