#if os(iOS)
    public import SwiftUI

    private struct NativeAnalysisSessionKey: EnvironmentKey {
        static let defaultValue: NativeAnalysisSession? = nil
    }

    public extension EnvironmentValues {
        var nativeAnalysisSession: NativeAnalysisSession? {
            get { self[NativeAnalysisSessionKey.self] }
            set { self[NativeAnalysisSessionKey.self] = newValue }
        }
    }

    public extension View {
        @MainActor
        func nativeAnalysis(_ session: NativeAnalysisSession?) -> some View {
            environment(\.nativeAnalysisSession, session)
        }
    }
#endif
