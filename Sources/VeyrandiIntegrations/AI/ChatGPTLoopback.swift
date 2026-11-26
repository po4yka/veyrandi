import Foundation
import Network
import VeyrandiApplication

final class ChatGPTLoopback: Sendable {
    private let listener: NWListener
    private let queue = DispatchQueue(label: "dev.po4yka.veyrandi.chatgpt.callback")

    init() throws {
        let parameters = NWParameters.tcp
        parameters.requiredLocalEndpoint = .hostPort(host: "127.0.0.1", port: .any)
        listener = try NWListener(using: parameters)
    }

    func receive(state: String, ready: @escaping @Sendable (URL) async -> Void) async throws -> URL {
        let (events, source) = AsyncThrowingStream<URL, any Error>.makeStream()
        listener.stateUpdateHandler = { [listener] status in
            switch status {
            case .ready:
                guard let port = listener.port,
                    let url = URL(string: "http://127.0.0.1:\(port.rawValue)/auth/callback")
                else {
                    source.finish(throwing: NativeAIFailure.signInFailed)
                    return
                }
                Task { await ready(url) }
            case .failed: source.finish(throwing: NativeAIFailure.signInFailed)
            case .cancelled: source.finish()
            default: break
            }
        }
        listener.newConnectionHandler = { [queue, listener] connection in
            connection.start(queue: queue)
            guard let port = listener.port else { connection.cancel(); return }
            queue.asyncAfter(deadline: .now() + 5) { connection.cancel() }
            Self.read(connection, previous: Data(), port: port.rawValue, state: state) { url in
                if let url { source.yield(url); source.finish() }
            }
        }
        listener.start(queue: queue)
        let timeout = Task {
            try await Task.sleep(for: .seconds(600))
            source.finish(throwing: NativeAIFailure.timedOut)
        }
        defer { timeout.cancel(); listener.cancel() }
        for try await url in events { return url }
        throw NativeAIFailure.cancelled
    }

    private static func read(
        _ connection: NWConnection, previous: Data, port: UInt16, state: String,
        finish: @escaping @Sendable (URL?) -> Void
    ) {
        connection.receive(minimumIncompleteLength: 1, maximumLength: 8192) { chunk, _, end, error in
            let data = previous + (chunk ?? Data())
            guard error == nil, data.count <= 16384 else { connection.cancel(); return }
            guard data.range(of: Data("\r\n\r\n".utf8)) != nil else {
                if end {
                    connection.cancel()
                } else {
                    read(connection, previous: data, port: port, state: state, finish: finish)
                }
                return
            }
            guard let text = String(data: data, encoding: .utf8) else { connection.cancel(); return }
            let lines = text.components(separatedBy: "\r\n")
            let words = lines[0].split(separator: " ")
            let host = "127.0.0.1:\(port)"
            let url: URL? =
                if words.count == 3, words[0] == "GET", words[1].hasPrefix("/auth/callback?"),
                    lines.dropFirst().contains(where: { $0.lowercased() == "host: " + host }),
                    let candidate = URL(string: "http://" + host + String(words[1])),
                    let items = URLComponents(url: candidate, resolvingAgainstBaseURL: false)?.queryItems,
                    items.filter({ $0.name == "state" }).map(\.value) == [state]
                { candidate } else { nil }
            let status = url == nil ? "400 Bad Request" : "200 OK"
            let reply =
                "HTTP/1.1 " + status
                + "\r\nCache-Control: no-store\r\nReferrer-Policy: no-referrer\r\n"
                + "Content-Length: 0\r\nConnection: close\r\n\r\n"
            connection.send(
                content: Data(reply.utf8),
                completion: .contentProcessed { _ in
                    connection.cancel()
                    finish(url)
                })
        }
    }
}
