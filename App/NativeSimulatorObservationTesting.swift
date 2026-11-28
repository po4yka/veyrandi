#if DEBUG && targetEnvironment(simulator)
    import Darwin
    import Foundation
    import OSLog
    import VeyrandiCore

    @MainActor
    enum NativeSimulatorObservationTesting {
        private enum Failure: String, Error {
            case configuration, directory, staleResponse, request, geometry, storageIO
        }

        private static let byteLimit = 16_384

        static func run() async {
            let arguments = ProcessInfo.processInfo.arguments
            guard !arguments.contains("-native-test-demo"),
                let store = identity("-native-test-store", in: arguments),
                let session = identity("-native-observation-session", in: arguments)
            else { return }
            do {
                try validateConfiguration(store: store)
                let directory = try sessionDirectory(store: store, session: session)
                for sequence in 1...65 {
                    let response = directory.appending(path: "response-\(sequence).json")
                    try await waitForRequest(in: directory, sequence: sequence)
                    let request = directory.appending(path: "request-\(sequence).json")
                    try respond(to: request, at: response, store: store, session: session, sequence: sequence)
                }
            } catch is CancellationError {
                return
            } catch {
                let failure = (error as? Failure) ?? .storageIO
                Logger(subsystem: "dev.po4yka.veyrandi", category: "synthetic-observation")
                    .error("Synthetic observation failed: \(failure.rawValue, privacy: .public)")
            }
        }

        private static func waitForRequest(in directory: URL, sequence: Int) async throws {
            while true {
                try Task.checkCancellation()
                try requireDirectory(directory)
                try requireAbsentEntry(directory.appending(path: "response-\(sequence).json"))
                let names = try FileManager.default.contentsOfDirectory(atPath: directory.path)
                for name in names where name.hasPrefix("request-") || name.hasPrefix("response-") {
                    let prefix = name.hasPrefix("request-") ? "request-" : "response-"
                    let digits = name.dropFirst(prefix.count).dropLast(5)
                    guard let number = Int(digits), (1...65).contains(number),
                        name == "\(prefix)\(number).json",
                        number < sequence || (prefix == "request-" && number == sequence)
                    else { throw Failure.request }
                }
                var status = stat()
                let request = directory.appending(path: "request-\(sequence).json")
                if request.path.withCString({ lstat($0, &status) }) == 0 { return }
                guard errno == ENOENT else { throw Failure.storageIO }
                try await Task.sleep(for: .milliseconds(50))
            }
        }

        private static func identity(_ flag: String, in arguments: [String]) -> UUID? {
            let positions = arguments.indices.filter { arguments[$0] == flag }
            guard positions.count == 1, let index = positions.first, arguments.indices.contains(index + 1) else {
                return nil
            }
            return UUID(uuidString: arguments[index + 1])
        }

        private static func validateConfiguration(store: UUID) throws {
            let configuration = try NativeStoreConfiguration.current()
            let support = try FileManager.default.url(
                for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: false)
            let root = support.appending(path: "NativeUITests/\(store.uuidString)")
            guard configuration.isolatedNamespace == store, configuration.spaceID.rawValue == store,
                configuration.deviceID == store,
                configuration.rootURL.standardizedFileURL.path == root.standardizedFileURL.path,
                configuration.url.standardizedFileURL.path
                    == root.appending(path: "ledger.sqlite").standardizedFileURL.path,
                root.standardizedFileURL.path == root.resolvingSymlinksInPath().path,
                Bundle.main.bundleIdentifier == "dev.po4yka.veyrandi"
            else { throw Failure.configuration }
        }

        private static func sessionDirectory(store: UUID, session: UUID) throws -> URL {
            var directory = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            try requireDirectory(directory)
            for component in [".local-output", "native-render-observation", store.uuidString, session.uuidString] {
                directory.append(path: component)
                try requireDirectory(directory)
            }
            let attributes = try FileManager.default.attributesOfItem(atPath: directory.path)
            guard (attributes[.posixPermissions] as? NSNumber)?.intValue == 0o700 else { throw Failure.directory }
            return directory
        }

        private static func requireDirectory(_ url: URL) throws {
            let attributes = try FileManager.default.attributesOfItem(atPath: url.path)
            guard attributes[.type] as? FileAttributeType == .typeDirectory,
                (attributes[.ownerAccountID] as? NSNumber)?.uint32Value == getuid(),
                url.standardizedFileURL == url.resolvingSymlinksInPath()
            else { throw Failure.directory }
        }

        private static func respond(
            to request: URL, at response: URL, store: UUID, session: UUID, sequence expected: Int
        ) throws {
            let bytes = try readRequest(request)
            guard let object = try JSONSerialization.jsonObject(with: bytes) as? [String: Any],
                try JSONSerialization.data(withJSONObject: object, options: [.sortedKeys]) == bytes,
                object["store"] as? String == store.uuidString, object["session"] as? String == session.uuidString,
                let operation = object["operation"] as? String,
                ["ping", "nativeChrome", "nativeGlyph"].contains(operation),
                let nonce = object["request"] as? String,
                let identity = UUID(uuidString: nonce), identity.uuidString == nonce,
                let sequence = object["sequence"] as? NSNumber,
                ["s", "i", "l", "q", "S", "I", "L", "Q"].contains(String(cString: sequence.objCType)),
                sequence == NSNumber(value: expected), let application = Bundle.main.bundleIdentifier
            else { throw Failure.request }
            var keys: Set<String> = ["store", "session", "request", "sequence", "operation"]
            if operation == "nativeGlyph" { keys.formUnion(["windowFrame", "backFrame"]) }
            guard Set(object.keys) == keys else { throw Failure.request }
            var body: [String: Any] = [
                "store": store.uuidString, "session": session.uuidString, "request": nonce, "sequence": expected,
                "operation": operation, "application": application, "result": "observed",
            ]
            if operation == "nativeChrome" {
                do { body["geometry"] = try NativeSimulatorObservationGeometry.observe() } catch {
                    throw Failure.geometry
                }
            }
            if operation == "nativeGlyph" {
                do {
                    body["capture"] = try NativeSimulatorGlyphObservation.observe(
                        windowFrame: object["windowFrame"], backFrame: object["backFrame"])
                } catch { throw Failure.geometry }
            }
            let result = try JSONSerialization.data(withJSONObject: body, options: [.sortedKeys])
            try requireDirectory(response.deletingLastPathComponent())
            guard result.count <= byteLimit else { throw Failure.request }
            try requireAbsentEntry(response)
            try publish(result, at: response, nonce: identity)
        }

        private static func publish(_ bytes: Data, at response: URL, nonce: UUID) throws {
            let temporary = response.deletingLastPathComponent()
                .appending(path: ".\(response.deletingPathExtension().lastPathComponent)-\(nonce.uuidString).tmp")
            let descriptor = temporary.path.withCString {
                open($0, O_WRONLY | O_CREAT | O_EXCL | O_NOFOLLOW | O_CLOEXEC, 0o600)
            }
            guard descriptor >= 0 else { throw Failure.storageIO }
            let file = FileHandle(fileDescriptor: descriptor, closeOnDealloc: true)
            do {
                try file.write(contentsOf: bytes)
                try file.close()
                do {
                    try FileManager.default.linkItem(at: temporary, to: response)
                } catch {
                    let failure = error as NSError
                    let underlying = failure.userInfo[NSUnderlyingErrorKey] as? NSError
                    let exists =
                        (failure.domain == NSPOSIXErrorDomain && failure.code == Int(EEXIST))
                        || (underlying?.domain == NSPOSIXErrorDomain && underlying?.code == Int(EEXIST))
                        || (failure.domain == NSCocoaErrorDomain
                            && failure.code == CocoaError.fileWriteFileExists.rawValue)
                    throw exists ? Failure.staleResponse : Failure.storageIO
                }
            } catch {
                do {
                    try file.close()
                } catch {
                    NativeStoreLog.failure("observation file close", error)
                }
                try FileManager.default.removeItem(at: temporary)
                throw error
            }
            try FileManager.default.removeItem(at: temporary)
        }

        private static func requireAbsentEntry(_ url: URL) throws {
            var status = stat()
            guard url.path.withCString({ lstat($0, &status) }) != 0 else { throw Failure.staleResponse }
            guard errno == ENOENT else { throw Failure.storageIO }
        }

        private static func readRequest(_ url: URL) throws -> Data {
            let descriptor = url.path.withCString { open($0, O_RDONLY | O_NOFOLLOW | O_CLOEXEC | O_NONBLOCK) }
            guard descriptor >= 0 else { throw Failure.storageIO }
            let file = FileHandle(fileDescriptor: descriptor, closeOnDealloc: true)
            defer {
                do {
                    try file.close()
                } catch {
                    NativeStoreLog.failure("observation file close", error)
                }
            }
            var status = stat()
            guard fstat(descriptor, &status) == 0, status.st_mode & S_IFMT == S_IFREG,
                status.st_uid == getuid(), status.st_size > 0, status.st_size <= byteLimit,
                url.standardizedFileURL == url.resolvingSymlinksInPath()
            else { throw Failure.request }
            guard let bytes = try file.read(upToCount: byteLimit + 1), !bytes.isEmpty, bytes.count <= byteLimit else {
                throw Failure.request
            }
            return bytes
        }
    }
#endif
