#if DEBUG
    import SwiftUI

    struct NativePreviewFixture<Value, Content: View>: View {
        private let result: Result<Value, any Error>
        private let content: (Value) -> Content

        init(_ make: () throws -> Value, @ViewBuilder content: @escaping (Value) -> Content) {
            result = Result(catching: make)
            self.content = content
        }

        var body: some View {
            switch result {
            case .success(let value): content(value)
            case .failure(let error): Text(verbatim: "Preview fixture failed: \(error)")
            }
        }
    }
#endif
