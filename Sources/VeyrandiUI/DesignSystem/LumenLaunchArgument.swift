#if DEBUG && os(iOS)
    import Foundation

    enum LumenLaunchArgument {
        static func double(_ name: String) -> Double? {
            let arguments = ProcessInfo.processInfo.arguments
            guard let index = arguments.firstIndex(of: "-\(name)"), index + 1 < arguments.count else { return nil }
            return Double(arguments[index + 1])
        }
    }
#endif
