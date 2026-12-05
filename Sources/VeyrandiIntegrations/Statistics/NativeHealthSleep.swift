#if canImport(HealthKit)
    public import Foundation
    import HealthKit
    public import VeyrandiApplication

    public struct NativeHealthSleep: NativeSleepSource {
        private let store = HKHealthStore()
        private let sleep = HKCategoryType(.sleepAnalysis)

        public init() {}

        public var isAvailable: Bool { HKHealthStore.isHealthDataAvailable() }

        public func accessRequested() async -> Bool {
            do {
                return try await store.statusForAuthorizationRequest(toShare: [], read: [sleep]) == .unnecessary
            } catch {
                NativeFailureLog.record("sleep access status", error)
                return false
            }
        }

        public func requestAccess() async throws {
            try await store.requestAuthorization(toShare: [], read: [sleep])
        }

        public func asleep(since start: Date) async throws -> [DateInterval] {
            let asleep = HKCategoryValueSleepAnalysis.allAsleepValues.map {
                HKQuery.predicateForCategorySamples(with: .equalTo, value: $0.rawValue)
            }
            let predicate = NSCompoundPredicate(andPredicateWithSubpredicates: [
                HKQuery.predicateForSamples(withStart: start, end: nil),
                NSCompoundPredicate(orPredicateWithSubpredicates: asleep),
            ])
            let query = HKSampleQueryDescriptor(
                predicates: [.categorySample(type: sleep, predicate: predicate)], sortDescriptors: [])
            return try await query.result(for: store).map { DateInterval(start: $0.startDate, end: $0.endDate) }
        }
    }
#endif
