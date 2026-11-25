import Foundation
import FoundationModels
public import VeyrandiApplication

public actor FoundationModelsCaptureExtractor: NativeCaptureExtractor {
    public init() {}

    public func extract(_ input: NativeCaptureInput) async throws -> NativeCaptureResult {
        try Task.checkCancellation()
        let baseline = NativeCaptureParser.parse(input)
        let model = SystemLanguageModel.default
        guard !baseline.items.isEmpty, case .available = model.availability,
            model.supportsLocale(Locale(identifier: input.localeIdentifier))
        else { return baseline }
        do {
            let prompt = try Self.prompt(input)
            let session = LanguageModelSession(model: model, instructions: Instructions(Self.instructions))
            let response = try await session.respond(
                to: Prompt(prompt), generating: OnDeviceCaptureResult.self,
                options: GenerationOptions(samplingMode: .greedy, maximumResponseTokens: 768))
            try Task.checkCancellation()
            let proposals = response.content.passages.map {
                NativeCaptureProposal(quote: $0.quote, name: $0.name, isIncome: $0.isIncome, category: $0.category)
            }
            return NativeCaptureProposals.merge(baseline, proposals: proposals, input: input)
        } catch is CancellationError {
            throw NativeCaptureFailure.cancelled
        } catch {
            return baseline
        }
    }

    private static let instructions = NativeCaptureProposals.instructions

    private static func prompt(_ input: NativeCaptureInput) throws -> String {
        try NativeCaptureProposals.prompt(input)
    }
}

@Generable
struct OnDeviceCapturePassage {
    @Guide(description: "One passage copied exactly from the input text. One payment or one income.")
    var quote: String
    @Guide(description: "A short name of the item or the payee, copied from the passage.")
    var name: String
    @Guide(description: "True only when the passage says that money was received.")
    var isIncome: Bool
    @Guide(description: "One category name copied from the listed categories, or an empty string.")
    var category: String
}

@Generable
struct OnDeviceCaptureResult {
    @Guide(description: "One entry for each payment or income in the text.", .count(0...12))
    var passages: [OnDeviceCapturePassage]
}
