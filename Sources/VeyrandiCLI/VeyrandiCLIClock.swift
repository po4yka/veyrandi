import Foundation

enum VeyrandiCLIClock {
    static let now: @Sendable () -> Date = { Date() }
}
