import VeyrandiCore

public extension NativeAnalysisRecord {
    func validate() throws {
        _ = try prepared.validatedContext()
        switch state {
        case .generating, .unknown:
            guard selection == nil, failure == nil, withheldUsage == nil else {
                throw NativeAnalysisFailure.invalidOutput
            }
        case .validated:
            guard let selection, failure == nil, withheldUsage == nil else {
                throw NativeAnalysisFailure.invalidOutput
            }
            _ = try prepared.answer(selection.reply)
        case .cancelled:
            guard selection == nil, failure == .cancelled else { throw NativeAnalysisFailure.invalidOutput }
        case .failed, .refused:
            guard selection == nil, failure != nil else { throw NativeAnalysisFailure.invalidOutput }
        default: throw NativeAnalysisFailure.invalidOutput
        }
    }
}
