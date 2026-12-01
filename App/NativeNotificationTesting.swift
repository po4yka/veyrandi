#if DEBUG
    import Foundation
    import Observation
    import VeyrandiApplication
    import VeyrandiCore

    enum NativeNotificationTestComposition {
        static func center(_ original: any NativeNotificationCenter, namespace: UUID?) -> any NativeNotificationCenter {
            guard let namespace,
                ProcessInfo.processInfo.arguments.contains("-native-test-hold-notification-authorization")
            else { return original }
            return NativeTestPendingAuthorization(original: original, namespace: namespace)
        }

        static func store(_ original: any NativeNotificationStore, namespace: UUID?) -> any NativeNotificationStore {
            let arguments = ProcessInfo.processInfo.arguments
            guard namespace != nil, let index = arguments.firstIndex(of: "-native-test-notification-read-fails"),
                arguments.indices.contains(index + 1), arguments[index + 1] == "1"
            else { return original }
            return NativeTestNotificationReadStore(original: original)
        }
    }

    @MainActor
    @Observable
    final class NativeTestNotificationRead {
        static let shared = NativeTestNotificationRead()
        var pending: UUID?
    }

    private struct NativeTestPendingAuthorization: NativeNotificationCenter {
        let original: any NativeNotificationCenter
        let namespace: UUID

        @MainActor
        func authorization() async throws -> NativeNotificationAuthorization {
            async let result = original.authorization()
            NativeTestNotificationRead.shared.pending = namespace
            defer { NativeTestNotificationRead.shared.pending = nil }
            try await Task.sleep(for: .seconds(120))
            return try await result
        }

        func requestAuthorization() async throws -> NativeNotificationAuthorization {
            try await original.requestAuthorization()
        }

        func replaceDailyLogging(_ schedule: NativeDailyLoggingSchedule) async throws {
            try await original.replaceDailyLogging(schedule)
        }

        func removeDailyLogging() async throws { try await original.removeDailyLogging() }

        func pendingDailyLogging() async throws -> NativeDailyLoggingSchedule? {
            try await original.pendingDailyLogging()
        }
    }

    private actor NativeTestNotificationReadStore: NativeNotificationStore {
        let original: any NativeNotificationStore
        private var failures = 1
        init(original: any NativeNotificationStore) { self.original = original }
        func read() async throws -> NativeNotificationPreferences {
            if failures > 0 {
                failures -= 1
                throw DomainValidationError.invalidState("controlled notification read")
            }
            return try await original.read()
        }
        func save(
            _ value: NativeNotificationPreferences, expectedRevision: Revision
        ) async throws -> NativeNotificationPreferences {
            try await original.save(value, expectedRevision: expectedRevision)
        }
    }
#endif
