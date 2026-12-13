public import Foundation

public protocol NativeDiagnosticReports: Sendable {
    var isEnabled: Bool { get }
    func setEnabled(_ enabled: Bool) throws
    func receive(_ payload: Data, at instant: Date) throws
    func reports() -> [NativeDiagnosticReport]
    func contents(of report: NativeDiagnosticReport) async throws -> String
}

public struct NativeDiagnosticReport: Hashable, Sendable, Identifiable {
    public let url: URL
    public let receivedAt: Date
    public var id: URL { url }

    public init(url: URL, receivedAt: Date) {
        self.url = url
        self.receivedAt = receivedAt
    }
}
