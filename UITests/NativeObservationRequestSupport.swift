import CoreFoundation
import Darwin
import Foundation
import ImageIO
import UIKit
import XCTest

/// Simulator-only synthetic observation client. No request can select a filesystem path.
@MainActor
final class NativeObservationRequestSupport {
    let store = UUID()
    let session = UUID()
    private let directory: URL
    private let byteLimit = 16_384
    private var sequence = 1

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

    func nativeGlyph(
        in app: XCUIApplication, test: XCTestCase, step: Int
    ) async throws -> ShellPixelContrast.GlyphReading {
        let window = app.windows.firstMatch, navigation = app.navigationBars["Contrast limit"]
        let back = navigation.buttons["BackButton"].firstMatch
        let before = try nativePose(window: window, navigation: navigation, back: back)
        let frameKeys = ["x", "y", "width", "height"]
        let fields = try ["windowFrame": "window", "backFrame": "back"].mapValues { key in
            let frame = try XCTUnwrap(before[key])
            return try frameKeys.map { try XCTUnwrap(frame[$0]) }
        }
        let response = try await exchange(operation: "nativeGlyph", fields: fields, in: test)
        let after = try nativePose(window: window, navigation: navigation, back: back)
        XCTAssertEqual(before, after, "Native glyph observation cannot change the actual AX pose.")
        let capture = try XCTUnwrap(response["capture"] as? [String: Any])
        let (png, coverage) = try qualifiedCoverage(capture, window: window.frame, back: back.frame)
        let original = back.screenshot(), screen = app.screenshot()
        let raster = try XCTUnwrap(original.image.cgImage)
        _ = try XCTUnwrap(
            original.image.imageOrientation == .up ? true : nil,
            "Original Back and coverage must have the same unrotated physical row convention.")
        _ = try XCTUnwrap(coverage.width == raster.width && coverage.height == raster.height ? true : nil)
        retain(png, name: "Complete native image-view alpha step \(step)", in: test, type: "public.png")
        for (name, screenshot) in [
            ("Whole original Back alongside alpha candidate", original),
            ("Full original screen alongside alpha candidate", screen),
        ] {
            let attachment = XCTAttachment(screenshot: screenshot)
            attachment.name = name + " step \(step)"; attachment.lifetime = .keepAlways; test.add(attachment)
        }
        retain(
            try JSONSerialization.data(withJSONObject: ["before": before, "after": after], options: [.sortedKeys]),
            name: "Actual native glyph AX poses step \(step)", in: test)
        let reading = try NativeExactValuePixels.glyphContrast(in: raster, coverage: coverage)
        retain(
            Data(
                ("Whole original Back step \(step); complete support: \(reading.supportCount); "
                    + "full coverage: \(reading.fullCoverageCount); canvas: \(reading.canvasCount); "
                    + "flat core: \(reading.flatCoreCount); source RGB: \(reading.foregroundRGB); "
                    + "canvas RGB: \(reading.backgroundRGB); source witnesses: "
                    + "\(reading.foregroundIndex),\(reading.backgroundIndex); ratio: \(reading.ratio); floor: 4.5").utf8
            ),
            name: "Original Back full-coverage contrast step \(step)", in: test, type: "public.utf8-plain-text")
        return reading
    }

    private func qualifiedCoverage(
        _ capture: [String: Any], window expectedWindow: CGRect, back expectedBack: CGRect
    ) throws -> (Data, CGImage) {
        XCTAssertEqual(
            Set(capture.keys),
            [
                "role", "qualified", "complete", "png", "windowFrame", "backFrame", "imageFrameInBack", "scale",
                "pixelWidth", "pixelHeight", "matchingAncestorCount", "stablePublicMetadata", "backing", "alphaAdopted",
                "viewBounds", "imageFrameInScreen", "ancestors", "imageMetadata",
                "preferredEqualsImageSymbolConfiguration", "clips", "stableResolvedDrawState",
            ])
        XCTAssertEqual(capture["role"] as? String, "nativeImageViewAlphaCandidate")
        let qualified = try XCTUnwrap(capture["qualified"] as? NSNumber)
        XCTAssertEqual(CFGetTypeID(qualified), CFBooleanGetTypeID())
        XCTAssertFalse(qualified.boolValue, "Capture observation alone cannot qualify native alpha.")
        let complete = try XCTUnwrap(capture["complete"] as? NSNumber)
        XCTAssertEqual(CFGetTypeID(complete), CFBooleanGetTypeID())
        XCTAssertTrue(complete.boolValue, "UIKit must report complete actual view data.")
        let encoded = try XCTUnwrap(capture["png"] as? String)
        let png = try XCTUnwrap(Data(base64Encoded: encoded))
        XCTAssertEqual(png.base64EncodedString(), encoded)
        let source = try XCTUnwrap(CGImageSourceCreateWithData(png as CFData, nil))
        _ = try XCTUnwrap(
            CGImageSourceGetType(source) as String? == "public.png" && CGImageSourceGetCount(source) == 1 ? true : nil,
            "The complete alpha candidate must be one actual PNG image.")
        let properties = try XCTUnwrap(CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any])
        let width = try XCTUnwrap((properties[kCGImagePropertyPixelWidth] as? NSNumber)?.intValue)
        let height = try XCTUnwrap((properties[kCGImagePropertyPixelHeight] as? NSNumber)?.intValue)
        _ = try XCTUnwrap(width > 0 && height > 0 && width <= 512 && height <= 512 ? true : nil)
        let coverage = try XCTUnwrap(CGImageSourceCreateImageAtIndex(source, 0, nil))
        let scale = try finiteNumber(capture["scale"])
        let windowFrame = try finiteRect(capture["windowFrame"]), backFrame = try finiteRect(capture["backFrame"])
        _ = try XCTUnwrap(
            windowFrame == expectedWindow && backFrame == expectedBack && scale > 0
                && [backFrame.minX, backFrame.minY, backFrame.width, backFrame.height].allSatisfy({
                    ($0 * scale).rounded() == $0 * scale
                })
                && backFrame.width * scale == Double(width) && backFrame.height * scale == Double(height)
                ? true : nil, "The independent AX pose and complete physical canvas must agree without fitting.")
        for key in ["stablePublicMetadata", "stableResolvedDrawState"] {
            let flag = try XCTUnwrap(capture[key] as? NSNumber)
            _ = try XCTUnwrap(CFGetTypeID(flag) == CFBooleanGetTypeID() && flag.boolValue ? true : nil)
        }
        let clips = try XCTUnwrap(capture["clips"] as? [[String: Any]])
        let safeFrames = [CGRect(origin: .zero, size: backFrame.size)] + (try safeClipFrames(clips, back: backFrame))
        let alpha = try alphaBytes(coverage)
        _ = try XCTUnwrap(
            ShellPixelContrast.supportFits(
                alpha: alpha, width: width, height: height, scale: scale,
                safeFrames: safeFrames) ? true : nil,
            "Every complete nonzero-alpha physical cell must fit every actual mapped ancestor clip.")
        return (png, coverage)
    }

    private func safeClipFrames(_ clips: [[String: Any]], back: CGRect) throws -> [CGRect] {
        try clips.map { clip in
            _ = try XCTUnwrap(
                Set(clip.keys) == [
                    "localBounds", "curve", "maskedCorners", "cornerRadius", "screenFrame", "safeFrameInBack",
                    "clipsToBounds", "masksToBounds", "positiveAxisScreenMapping",
                ] ? true : nil)
            var flags: [String: Bool] = [:]
            for key in ["positiveAxisScreenMapping", "clipsToBounds", "masksToBounds"] {
                let value = try XCTUnwrap(clip[key] as? NSNumber)
                _ = try XCTUnwrap(CFGetTypeID(value) == CFBooleanGetTypeID() ? true : nil)
                flags[key] = value.boolValue
            }
            _ = try XCTUnwrap(
                flags["positiveAxisScreenMapping"] == true
                    && (flags["clipsToBounds"] == true || flags["masksToBounds"] == true) ? true : nil)
            let radius = try finiteNumber(clip["cornerRadius"]), corners = try finiteNumber(clip["maskedCorners"])
            _ = try XCTUnwrap((0...15).contains(corners) && corners.rounded() == corners ? true : nil)
            let bounds = try finiteRect(clip["localBounds"]), frame = try finiteRect(clip["screenFrame"])
            let local = try XCTUnwrap(
                ShellPixelContrast.clipInterior(
                    bounds: bounds, radius: radius,
                    curve: try XCTUnwrap(clip["curve"] as? String), maskedCorners: Int(corners)),
                "Only the documented observed rounded-clip profiles can qualify complete support.")
            let scaleX = frame.width / bounds.width, scaleY = frame.height / bounds.height
            let expected = CGRect(
                x: frame.minX + (local.minX - bounds.minX) * scaleX - back.minX,
                y: frame.minY + (local.minY - bounds.minY) * scaleY - back.minY,
                width: local.width * scaleX, height: local.height * scaleY)
            let supplied = try finiteRect(clip["safeFrameInBack"])
            _ = try XCTUnwrap(
                expected == supplied ? true : nil,
                "Independent actual-bound mapping must equal the complete supplied safe frame.")
            return expected
        }
    }

    private func finiteNumber(_ value: Any?) throws -> Double {
        let number = try XCTUnwrap(value as? NSNumber)
        return try XCTUnwrap(
            CFGetTypeID(number) == CFNumberGetTypeID() && number.doubleValue.isFinite
                ? number.doubleValue : nil)
    }

    private func finiteRect(_ value: Any?) throws -> CGRect {
        let array = try XCTUnwrap(value as? [Any])
        _ = try XCTUnwrap(array.count == 4 ? true : nil)
        let values = try array.map { try finiteNumber($0) }
        let rect = CGRect(x: values[0], y: values[1], width: values[2], height: values[3])
        return try XCTUnwrap(
            rect.width > 0 && rect.height > 0 && rect.maxX.isFinite && rect.maxY.isFinite
                ? rect : nil)
    }

    private func alphaBytes(_ image: CGImage) throws -> [UInt8] {
        var bytes = [UInt8](repeating: 0, count: image.width * image.height * 4)
        let space = try XCTUnwrap(CGColorSpace(name: CGColorSpace.sRGB))
        try bytes.withUnsafeMutableBytes { buffer in
            let context = try XCTUnwrap(
                CGContext(
                    data: buffer.baseAddress, width: image.width, height: image.height,
                    bitsPerComponent: 8, bytesPerRow: image.width * 4, space: space,
                    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue | CGBitmapInfo.byteOrder32Big.rawValue))
            context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
        }
        return stride(from: 3, to: bytes.count, by: 4).map { bytes[$0] }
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

    private func exchange(
        operation: String, fields: [String: Any] = [:],
        beforePublication: (@MainActor () async throws -> Void)? = nil, in test: XCTestCase
    ) async throws -> [String: Any] {
        try Self.requireDirectory(directory)
        _ = try XCTUnwrap((1...65).contains(sequence) ? true : nil)
        let request = UUID()
        var body = requestBody(operation: operation, nonce: request.uuidString)
        for (key, value) in fields { body[key] = value }
        let bytes = try JSONSerialization.data(withJSONObject: body, options: [.sortedKeys])
        try await writeRequest(bytes, beforePublication: beforePublication, in: test)
        let responseURL = directory.appending(path: "response-\(sequence).json")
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
        if operation == "nativeGlyph" { keys.insert("capture") }
        XCTAssertEqual(Set(object.keys), keys)
        for (key, value) in [
            "store": store.uuidString, "session": session.uuidString, "request": request.uuidString,
            "operation": operation, "application": "dev.po4yka.veyrandi", "result": "observed",
        ] {
            XCTAssertEqual(object[key] as? String, value, "The app response must match \(key).")
        }
        let actualSequence = try XCTUnwrap(object["sequence"] as? NSNumber)
        let integerTypes: Set<String> = ["s", "i", "l", "q", "S", "I", "L", "Q"]
        XCTAssertTrue(
            integerTypes.contains(String(cString: actualSequence.objCType)),
            "Sequence must be an integer, not a boolean or floating-point number.")
        XCTAssertEqual(actualSequence, NSNumber(value: sequence))
        sequence += 1
        return object
    }

    private func requestBody(operation: String, nonce: String) -> [String: Any] {
        [
            "store": store.uuidString, "session": session.uuidString, "request": nonce,
            "sequence": sequence, "operation": operation,
        ]
    }

    private func writeRequest(
        _ bytes: Data, beforePublication: (@MainActor () async throws -> Void)? = nil, in test: XCTestCase
    ) async throws {
        try Self.requireDirectory(directory)
        _ = try XCTUnwrap(bytes.count <= byteLimit ? true : nil)
        let request = directory.appending(path: "request-\(sequence).json")
        _ = try XCTUnwrap(try entry(at: request) == nil ? true : nil)
        try await publishRequest(bytes, at: request, beforePublication: beforePublication)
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
        try await publishFault(fault, in: test)
        let predicate = NSPredicate { _, _ in
            MainActor.assumeIsolated {
                do { return try self.entry(at: response) != original } catch { return true }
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

    private func publishFault(_ fault: Fault, in test: XCTestCase) async throws {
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
        try await writeRequest(bytes, in: test)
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

private extension NativeObservationRequestSupport {
    func publishRequest(
        _ bytes: Data, at request: URL, beforePublication: (@MainActor () async throws -> Void)?
    ) async throws {
        // Foundation atomic-write temporaries use the reserved request prefix.
        let temporary = directory.appending(
            path: ".\(request.deletingPathExtension().lastPathComponent)-\(UUID().uuidString).tmp")
        let descriptor = temporary.path.withCString {
            open($0, O_WRONLY | O_CREAT | O_EXCL | O_NOFOLLOW | O_CLOEXEC, 0o600)
        }
        _ = try XCTUnwrap(descriptor >= 0 ? true : nil, "Request staging must be exclusive and nonsymlink.")
        let file = FileHandle(fileDescriptor: descriptor, closeOnDealloc: true)
        do {
            try file.write(contentsOf: bytes)
            try file.close()
            if let beforePublication { try await beforePublication() }
            try FileManager.default.linkItem(at: temporary, to: request)
        } catch {
            try? file.close()
            try FileManager.default.removeItem(at: temporary)
            throw error
        }
        try FileManager.default.removeItem(at: temporary)
    }
}

extension NativeObservationRequestSupport {
    func assertStagedPublicationWaitsForCommit(in test: XCTestCase) async throws {
        let request = directory.appending(path: "request-\(sequence).json")
        let response = directory.appending(path: "response-\(sequence).json")
        let existing = Set(try FileManager.default.contentsOfDirectory(atPath: directory.path))
        _ = try await exchange(
            operation: "ping",
            beforePublication: {
                let names = Set(try FileManager.default.contentsOfDirectory(atPath: self.directory.path))
                XCTAssertTrue(existing.isSubset(of: names))
                let staged = names.subtracting(existing)
                XCTAssertEqual(staged.count, 1)
                XCTAssertFalse(staged.contains { $0.hasPrefix("request-") || $0.hasPrefix("response-") })
                XCTAssertNil(try self.entry(at: request)); XCTAssertNil(try self.entry(at: response))
                let appeared = XCTNSPredicateExpectation(
                    predicate: NSPredicate { _, _ in FileManager.default.fileExists(atPath: response.path) },
                    object: nil)
                appeared.isInverted = true
                let result = await XCTWaiter.fulfillment(of: [appeared], timeout: 10)
                XCTAssertEqual(result, .completed, "A staged request must not produce a response.")
                _ = try XCTUnwrap(result == .completed ? true : nil)
            }, in: test)
    }

    func assertPublicationDoesNotReplaceConcurrentEntry(in test: XCTestCase) async throws {
        let request = directory.appending(path: "request-1.json")
        let retained = Data("existing synthetic entry".utf8)
        var collisionCreated = false
        do {
            try await writeRequest(
                Data("replacement synthetic entry".utf8),
                beforePublication: {
                    collisionCreated = FileManager.default.createFile(
                        atPath: request.path, contents: retained, attributes: [.posixPermissions: 0o600])
                    XCTAssertTrue(collisionCreated)
                }, in: test)
            XCTFail("Publication must fail when the final entry already exists.")
        } catch {
            let failure = error as NSError
            let underlying = failure.userInfo[NSUnderlyingErrorKey] as? NSError
            let exists =
                (failure.domain == NSPOSIXErrorDomain && failure.code == Int(EEXIST))
                || (underlying?.domain == NSPOSIXErrorDomain && underlying?.code == Int(EEXIST))
                || (failure.domain == NSCocoaErrorDomain && failure.code == CocoaError.fileWriteFileExists.rawValue)
            XCTAssertTrue(exists, "The failure must identify the existing final entry.")
        }
        XCTAssertTrue(collisionCreated)
        XCTAssertEqual(try Data(contentsOf: request), retained)
        XCTAssertEqual(try FileManager.default.contentsOfDirectory(atPath: directory.path), ["request-1.json"])
    }
}
