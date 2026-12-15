public import Foundation

public struct NativeAgentLines<Bytes: AsyncSequence>: AsyncSequence where Bytes.Element == UInt8 {
    private let bytes: Bytes

    public init(_ bytes: Bytes) { self.bytes = bytes }

    public func makeAsyncIterator() -> AsyncIterator { AsyncIterator(bytes: bytes.makeAsyncIterator()) }

    public struct AsyncIterator: AsyncIteratorProtocol {
        fileprivate var bytes: Bytes.AsyncIterator

        public mutating func next(isolation actor: isolated (any Actor)?) async throws(Bytes.Failure) -> Data? {
            var line = Data()
            while let byte = try await bytes.next(isolation: actor) {
                guard byte == UInt8(ascii: "\n") else {
                    line.append(byte)
                    continue
                }
                if line.last == UInt8(ascii: "\r") { line.removeLast() }
                return line
            }
            return line.isEmpty ? nil : line
        }
    }
}
