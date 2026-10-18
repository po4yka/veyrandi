import CoreFoundation
import Darwin
import Foundation
import UIKit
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
        _ = try await exchange(operation: "ping", in: test)
    }

    func nativeChrome(in app: XCUIApplication, test: XCTestCase) async throws {
        let window = app.windows.firstMatch
        let navigation = app.navigationBars["Contrast limit"]
        let back = navigation.buttons["BackButton"].firstMatch
        let before = try nativePose(window: window, navigation: navigation, back: back)
        let response = try await exchange(operation: "nativeChrome", in: test)
        let after = try nativePose(window: window, navigation: navigation, back: back)
        XCTAssertEqual(before, after, "The actual native window, bar and Back must retain the same finite pose.")
        let geometry = try XCTUnwrap(response["geometry"] as? [String: Any])
        XCTAssertEqual(geometry["role"] as? String, "publicNativeChromeMetadata")
        let qualified = try XCTUnwrap(geometry["qualified"] as? NSNumber)
        XCTAssertEqual(CFGetTypeID(qualified), CFBooleanGetTypeID(), "Qualification must be an actual JSON boolean.")
        XCTAssertFalse(qualified.boolValue, "Public metadata alone cannot qualify native image ownership.")
        let screenPixels = app.screenshot(), backPixels = back.screenshot()
        let fullRaster = try XCTUnwrap(screenPixels.image.cgImage)
        let backRaster = try XCTUnwrap(backPixels.image.cgImage)
        let observations: [String: Any] = [
            "role": "independentNativeAXPoseAndOriginalRasters", "qualified": false,
            "before": before, "after": after,
            "fullScreen": [
                "pixelWidth": fullRaster.width, "pixelHeight": fullRaster.height,
                "imageOrientation": screenPixels.image.imageOrientation.rawValue,
            ],
            "wholeBack": [
                "pixelWidth": backRaster.width, "pixelHeight": backRaster.height,
                "imageOrientation": backPixels.image.imageOrientation.rawValue,
            ],
        ]
        retain(
            try JSONSerialization.data(withJSONObject: observations, options: [.sortedKeys]),
            name: "Independent actual Budget AX pose and whole original raster dimensions", in: test)
        let screen = XCTAttachment(screenshot: screenPixels)
        screen.name = "Budget initial light pose alongside actual unqualified native metadata"
        screen.lifetime = .keepAlways; test.add(screen)
        let control = XCTAttachment(screenshot: backPixels)
        control.name = "Budget initial whole original Back alongside unqualified native metadata"
        control.lifetime = .keepAlways; test.add(control)
    }

    private func nativePose(
        window: XCUIElement, navigation: XCUIElement, back: XCUIElement
    ) throws -> [String: [String: Double]] {
        let frames = ["window": window.frame, "navigation": navigation.frame, "back": back.frame]
        let valid = frames.values.allSatisfy {
            $0.minX.isFinite && $0.minY.isFinite && $0.maxX.isFinite && $0.maxY.isFinite
                && $0.width.isFinite && $0.height.isFinite
                && $0.width > 0 && $0.height > 0
        }
        _ = try XCTUnwrap(valid ? true : nil, "The independently observed native pose needs finite positive frames.")
        let windowFrame = try XCTUnwrap(frames["window"]), barFrame = try XCTUnwrap(frames["navigation"])
        let backFrame = try XCTUnwrap(frames["back"])
        XCTAssertEqual(back.label, "Planning")
        XCTAssertTrue(back.exists && back.isHittable && barFrame.contains(backFrame) && windowFrame.contains(backFrame))
        return frames.mapValues {
            ["x": Double($0.minX), "y": Double($0.minY), "width": Double($0.width), "height": Double($0.height)]
        }
    }

    private func exchange(operation: String, in test: XCTestCase) async throws -> [String: Any] {
        try Self.requireDirectory(directory)
        let request = UUID()
        let body = requestBody(operation: operation, nonce: request.uuidString)
        let bytes = try JSONSerialization.data(withJSONObject: body, options: [.sortedKeys])
        try writeRequest(bytes, in: test)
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
        var keys: Set<String> = ["store", "session", "request", "sequence", "operation", "application", "result"]
        if operation == "nativeChrome" { keys.insert("geometry") }
        XCTAssertEqual(Set(object.keys), keys)
        for (key, value) in [
            "store": store.uuidString, "session": session.uuidString, "request": request.uuidString,
            "operation": operation, "application": "dev.po4yka.veyrandi", "result": "observed",
        ] {
            XCTAssertEqual(object[key] as? String, value, "The app response must match \(key).")
        }
        let sequence = try XCTUnwrap(object["sequence"] as? NSNumber)
        let integerTypes: Set<String> = ["s", "i", "l", "q", "S", "I", "L", "Q"]
        XCTAssertTrue(
            integerTypes.contains(String(cString: sequence.objCType)),
            "Sequence must be an integer, not a boolean or floating-point number.")
        XCTAssertEqual(sequence, NSNumber(value: 1))
        return object
    }

    private func requestBody(operation: String, nonce: String) -> [String: Any] {
        [
            "store": store.uuidString, "session": session.uuidString, "request": nonce,
            "sequence": 1, "operation": operation,
        ]
    }

    private func writeRequest(_ bytes: Data, in test: XCTestCase) throws {
        try Self.requireDirectory(directory)
        _ = try XCTUnwrap(bytes.count <= byteLimit ? true : nil)
        let request = directory.appending(path: "request-1.json")
        _ = try XCTUnwrap(try entry(at: request) == nil ? true : nil)
        try bytes.write(to: request, options: .atomic)
        retain(bytes, name: "Actual synthetic observation request", in: test)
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

extension NativeObservationRequestSupport {
    enum Fault {
        case missingObservationFlag, malformedRequestUUID, foreignStore, duplicateJSONKeys, danglingResponse,
            fifoRequest
    }

    private struct Entry: Equatable {
        let device: Int64
        let inode: UInt64
        let mode: UInt16
        let link: String?
    }

    func launchArguments(for fault: Fault) -> [String] {
        if fault == .missingObservationFlag {
            return ShellLaunch.english + ["-native-test-store", store.uuidString]
        }
        return launchArguments
    }

    func prepare(_ fault: Fault) throws {
        guard fault == .danglingResponse else { return }
        try Self.requireDirectory(directory)
        let response = directory.appending(path: "response-1.json")
        _ = try XCTUnwrap(try entry(at: response) == nil ? true : nil)
        try FileManager.default.createSymbolicLink(
            atPath: response.path, withDestinationPath: "missing-response-target")
    }

    func assertRejected(_ fault: Fault, in test: XCTestCase) async throws {
        let response = directory.appending(path: "response-1.json")
        let original = try entry(at: response)
        if fault == .danglingResponse {
            XCTAssertEqual(try XCTUnwrap(original).link, "missing-response-target")
        } else {
            XCTAssertNil(original)
        }
        try publishFault(fault, in: test)
        let predicate = NSPredicate { _, _ in
            MainActor.assumeIsolated {
                do { return try entry(at: response) != original } catch { return true }
            }
        }
        let expectation = XCTNSPredicateExpectation(predicate: predicate, object: nil)
        expectation.isInverted = true
        let result = await XCTWaiter.fulfillment(of: [expectation], timeout: 10)
        let final = try entry(at: response)
        let diagnostic =
            "fault: \(fault); waiter: \(result.rawValue)\n"
            + "before: \(String(describing: original)); after: \(String(describing: final))"
        retain(
            Data(diagnostic.utf8),
            name: "Actual synthetic negative response entry observation", in: test, type: "public.utf8-plain-text")
        XCTAssertEqual(result, .completed, "An invalid request must not create or replace any response entry.")
        XCTAssertEqual(final, original)
        if fault == .danglingResponse {
            XCTAssertNil(try entry(at: directory.appending(path: "missing-response-target")))
        }
        let files = try FileManager.default.contentsOfDirectory(atPath: directory.path)
        XCTAssertFalse(files.contains { $0.hasPrefix(".response-1-") }, "No publication temporary may remain.")
    }

    private func publishFault(_ fault: Fault, in test: XCTestCase) throws {
        if fault == .fifoRequest {
            let request = directory.appending(path: "request-1.json")
            _ = try XCTUnwrap(try entry(at: request) == nil ? true : nil)
            _ = try XCTUnwrap(request.path.withCString { mkfifo($0, 0o600) } == 0 ? true : nil)
            retain(
                Data("Owned request-1.json is an actual FIFO; no writer is opened.".utf8),
                name: "Actual synthetic FIFO request", in: test, type: "public.utf8-plain-text")
            return
        }
        let nonce = fault == .malformedRequestUUID ? "not-a-uuid" : UUID().uuidString
        var body = requestBody(operation: "ping", nonce: nonce)
        if fault == .foreignStore { body["store"] = UUID().uuidString }
        var bytes = try JSONSerialization.data(withJSONObject: body, options: [.sortedKeys])
        if fault == .duplicateJSONKeys {
            bytes = Data("{\"operation\":\"ping\",".utf8) + bytes.dropFirst()
        }
        try writeRequest(bytes, in: test)
    }

    private func entry(at url: URL) throws -> Entry? {
        var status = stat()
        if url.path.withCString({ lstat($0, &status) }) != 0 {
            guard errno == ENOENT else { throw NSError(domain: NSPOSIXErrorDomain, code: Int(errno)) }
            return nil
        }
        let link =
            status.st_mode & S_IFMT == S_IFLNK
            ? try FileManager.default.destinationOfSymbolicLink(atPath: url.path) : nil
        return Entry(device: Int64(status.st_dev), inode: UInt64(status.st_ino), mode: status.st_mode, link: link)
    }
}
