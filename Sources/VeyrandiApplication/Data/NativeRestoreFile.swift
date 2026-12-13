public import Foundation

public final class NativeRestoreFile: Sendable {
    public let url: URL
    private let release: @Sendable () -> Void

    public init(url: URL, release: @escaping @Sendable () -> Void = {}) {
        self.url = url
        self.release = release
    }

    deinit { release() }
}
