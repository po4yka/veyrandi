import FoundationModels
import VeyrandiApplication

@Generable
struct OnDeviceConversationSentence {
    @Guide(description: "One sentence. Each amount is a token such as {v3}. No digits and no currency.")
    let text: String
    @Guide(description: "The ids of the values and records that support the sentence.")
    let evidence: [String]
}

@Generable
struct OnDeviceConversationChange {
    @Guide(description: "A record id from the input.")
    let record: String
    @Guide(description: "The kind of change.", .anyOf(["category", "tags", "account"]))
    let kind: String
    @Guide(description: "Kind category: a category id from the input, or empty to remove the category.")
    let category: String
    @Guide(description: "Kind tags: tag ids from the input that join the record.")
    let tags: [String]
    @Guide(description: "Kind account: an account id from the input in the same currency.")
    let account: String
}

@Generable
struct OnDeviceConversationReply {
    let sentences: [OnDeviceConversationSentence]
    let changes: [OnDeviceConversationChange]
}
