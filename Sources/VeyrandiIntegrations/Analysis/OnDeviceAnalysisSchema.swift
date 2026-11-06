import FoundationModels
import VeyrandiApplication

@Generable
enum OnDeviceAnalysisSection {
    case balances, needsReview, coverage, drivers, offsets
    var value: NativeAnalysisSection {
        switch self {
        case .balances: .balances
        case .needsReview: .needsReview
        case .coverage: .coverage
        case .drivers: .drivers
        case .offsets: .offsets
        }
    }
}

@Generable
struct OnDeviceAnalysisBlock {
    @Guide(
        description: """
            Use balances for balance, needsReview for deficit, coverage for beforeOpening or missingOpening, \
            drivers for increase, offsets for decrease.
            """)
    var section: OnDeviceAnalysisSection
    @Guide(
        description: "Copy the exact fact identifiers from input. Each selected identifier appears once.",
        .count(1...32))
    var factIDs: [String]
}

@Generable
struct OnDeviceAnalysisResult {
    @Guide(
        description: "Group selected facts by section. Use each section once. Return no blocks when no facts match.",
        .count(0...3))
    var blocks: [OnDeviceAnalysisBlock]
}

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
    @Guide(description: "A category id from the input, or empty to remove the category.")
    let category: String
}

@Generable
struct OnDeviceConversationReply {
    let sentences: [OnDeviceConversationSentence]
    let changes: [OnDeviceConversationChange]
}
