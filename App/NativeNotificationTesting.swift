#if DEBUG
    import Foundation
    import VeyrandiApplication
    import VeyrandiCore

    enum NativeNotificationTestComposition {
        static func store(_ original: any NativeNotificationStore, namespace: UUID?) -> any NativeNotificationStore {
            let arguments = ProcessInfo.processInfo.arguments
            guard namespace != nil, let index = arguments.firstIndex(of: "-native-test-notification-read-fails"),
                arguments.indices.contains(index + 1), arguments[index + 1] == "2"
            else { return original }
            return NativeTestNotificationReadStore(original: original)
        }
    }

    private actor NativeTestNotificationReadStore: NativeNotificationStore {
        let original: any NativeNotificationStore
        private var failures = 2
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
