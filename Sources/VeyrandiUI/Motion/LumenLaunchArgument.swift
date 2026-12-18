#if DEBUG && os(iOS)
    import Foundation

    enum LumenLaunchArgument {
        static let stopped = Set(string("overview-probe-stop")?.split(separator: ",").map(String.init) ?? [])

        #if targetEnvironment(simulator)
            static let traceMotion =
                string("native-test-store").flatMap(UUID.init(uuidString:)) != nil
                && ProcessInfo.processInfo.arguments.contains("-native-test-demo")
                && ProcessInfo.processInfo.arguments.contains("-native-test-motion")
        #endif

        static let tiltPeriod = double("overview-probe-tilt-period")

        static func double(_ name: String) -> Double? {
            string(name).flatMap(Double.init)
        }

        static func string(_ name: String) -> String? {
            let arguments = ProcessInfo.processInfo.arguments
            guard let index = arguments.firstIndex(of: "-\(name)"), index + 1 < arguments.count else { return nil }
            return arguments[index + 1]
        }
    }
#endif
