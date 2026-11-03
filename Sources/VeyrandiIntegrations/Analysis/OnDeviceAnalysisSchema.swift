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

struct OnDeviceAnalysisPrompt: Encodable {
    /// The rank orders spending facts by the size of their change; balance facts have none.
    struct Fact: Encodable { let id: String; let kind: String; let rank: Int? }
    let question: String
    let facts: [Fact]
    init(_ input: NativeAnalysisModelInput) {
        question = input.question.rawValue
        facts = input.facts.map { .init(id: $0.id, kind: $0.kind.rawValue, rank: $0.rank) }
    }
}
