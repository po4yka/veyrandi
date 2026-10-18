import Darwin
import Foundation
import XCTest

/// Simulator-only synthetic observation client. No request can select a filesystem path.
@MainActor
struct NativeObservationRequestSupport {
    let store = UUID()
    let session = UUID()
    private let directory: URL
    private let byteLimit = 16_384

    var launchArguments: [String] {
        ShellLaunch.english + [
            "-native-test-store", store.uuidString, "-native-observation-session", session.uuidString,
        ]
    }

    init() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        try Self.requireDirectory(root)
        var parent = root
        for component in [".local-output", "native-render-observation", store.uuidString] {
            parent.append(path: component)
            if !FileManager.default.fileExists(atPath: parent.path) {
                try FileManager.default.createDirectory(at: parent, withIntermediateDirectories: false)
            }
            try Self.requireDirectory(parent)
        }
        let fresh = parent.appending(path: session.uuidString)
        guard fresh.path.withCString({ mkdir($0, 0o700) }) == 0 else {
            throw NSError(domain: NSPOSIXErrorDomain, code: Int(errno))
        }
        try Self.requireDirectory(fresh)
        directory = fresh
    }

    func ping(in test: XCTestCase) async throws {
        try Self.requireDirectory(directory)
        let request = UUID()
        let body: [String: Any] = [
            "store": store.uuidString, "session": session.uuidString, "request": request.uuidString,
            "sequence": 1, "operation": "ping",
        ]
        let bytes = try JSONSerialization.data(withJSONObject: body, options: [.sortedKeys])
        _ = try XCTUnwrap(bytes.count <= byteLimit ? true : nil)
        let requestURL = directory.appending(path: "request-1.json")
        _ = try XCTUnwrap(!FileManager.default.fileExists(atPath: requestURL.path) ? true : nil)
        try bytes.write(to: requestURL, options: .atomic)
        retain(bytes, name: "Actual synthetic observation request", in: test)
        let responseURL = directory.appending(path: "response-1.json")
        let predicate = NSPredicate { _, _ in
            FileManager.default.fileExists(atPath: responseURL.path)
        }
        let expectation = XCTNSPredicateExpectation(predicate: predicate, object: nil)
        let result = await XCTWaiter.fulfillment(of: [expectation], timeout: 10)
        if result != .completed {
            retain(
                Data("No matching app response within 10 seconds; waiter: \(result.rawValue)".utf8),
                name: "Synthetic observation response timeout", in: test, type: "public.utf8-plain-text")
        }
        _ = try XCTUnwrap(result == .completed ? true : nil, "The installed app must answer its actual request.")
        let response = try readResponse(responseURL)
        retain(response, name: "Actual synthetic observation response", in: test)
        let object = try XCTUnwrap(try JSONSerialization.jsonObject(with: response) as? [String: Any])
        // Canonical sorted JSON prevents duplicate keys from becoming accepted response evidence.
        let canonical = try JSONSerialization.data(withJSONObject: object, options: [.sortedKeys])
        _ = try XCTUnwrap(canonical == response ? true : nil, "The response must use canonical sorted JSON.")
        let keys: Set<String> = ["store", "session", "request", "sequence", "operation", "application", "result"]
        XCTAssertEqual(Set(object.keys), keys)
        for (key, value) in [
            "store": store.uuidString, "session": session.uuidString, "request": request.uuidString,
            "operation": "ping", "application": "dev.po4yka.veyrandi", "result": "observed",
        ] {
            XCTAssertEqual(object[key] as? String, value, "The app response must match \(key).")
        }
        let sequence = try XCTUnwrap(object["sequence"] as? NSNumber)
        let integerTypes: Set<String> = ["s", "i", "l", "q", "S", "I", "L", "Q"]
        XCTAssertTrue(
            integerTypes.contains(String(cString: sequence.objCType)),
            "Sequence must be an integer, not a boolean or floating-point number.")
        XCTAssertEqual(sequence, NSNumber(value: 1))
    }

    private func readResponse(_ url: URL) throws -> Data {
        try Self.requireDirectory(directory)
        let descriptor = url.path.withCString { open($0, O_RDONLY | O_NOFOLLOW | O_CLOEXEC | O_NONBLOCK) }
        _ = try XCTUnwrap(descriptor >= 0 ? true : nil, "The response must open without following a symlink.")
        let file = FileHandle(fileDescriptor: descriptor, closeOnDealloc: true)
        defer { try? file.close() }
        var status = stat()
        _ = try XCTUnwrap(
            fstat(descriptor, &status) == 0 && status.st_mode & S_IFMT == S_IFREG
                && status.st_uid == getuid() && status.st_size > 0 && status.st_size <= byteLimit
                && url.standardizedFileURL == url.resolvingSymlinksInPath() ? true : nil,
            "A response must be an owned bounded regular file without symlinks.")
        let bytes = try XCTUnwrap(try file.read(upToCount: byteLimit + 1))
        _ = try XCTUnwrap(!bytes.isEmpty && bytes.count <= byteLimit ? true : nil, "Response JSON must be bounded.")
        return bytes
    }

    private static func requireDirectory(_ url: URL) throws {
        let attributes = try FileManager.default.attributesOfItem(atPath: url.path)
        _ = try XCTUnwrap(
            attributes[.type] as? FileAttributeType == .typeDirectory
                && (attributes[.ownerAccountID] as? NSNumber)?.uint32Value == getuid()
                && url.standardizedFileURL == url.resolvingSymlinksInPath() ? true : nil,
            "Observation directories must be canonical, owned and nonsymlink.")
    }

    private func retain(_ bytes: Data, name: String, in test: XCTestCase, type: String = "public.json") {
        let attachment = XCTAttachment(data: bytes, uniformTypeIdentifier: type)
        attachment.name = name; attachment.lifetime = .keepAlways
        test.add(attachment)
    }
}
