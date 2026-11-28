import OSLog
import VeyrandiApplication

enum NativeFailureLogSink {
    private static let logger = Logger(subsystem: "dev.po4yka.veyrandi", category: "failure")

    static func install() {
        NativeFailureLog.install { stage, domain, code in
            logger.error("\(stage) failed: \(domain) \(code)")
        }
    }
}
