#if os(iOS)
    import Foundation
    import VeyrandiApplication

    struct NativeWaitThread: Identifiable, Hashable {
        enum Way: Int { case back = -1, open, past }

        let id: UUID
        let way: Way
        let passed: Double
        var lane = 0

        var decided: Bool { way != .open }

        init?(_ wait: NativePurchaseWait, now: Date) {
            switch wait.outcome {
            case nil: way = .open
            case .bought: way = .past
            case .skipped: way = .back
            case .removed: return nil
            }
            id = wait.id
            let whole = wait.endsAt.timeIntervalSince(wait.startedAt)
            let time = (wait.decidedAt ?? now).timeIntervalSince(wait.startedAt)
            passed = whole > 0 ? min(max((time / whole * 100).rounded(.down) / 100, 0), 1) : 1
        }
    }

    struct NativeWaitThreads: Equatable {
        static let lanes = 7
        private static let recent: TimeInterval = 30 * 86_400

        let waits: [NativePurchaseWait]
        let threads: [NativeWaitThread]

        init(waits: [NativePurchaseWait], now: Date, after previous: Self? = nil) {
            self.waits = waits
            let before = Dictionary(uniqueKeysWithValues: (previous?.threads ?? []).map { ($0.id, $0) })
            threads = [NativeWaitDecisions.open(waits), Self.decided(waits, now: now)].flatMap { group in
                Self.placed(group.prefix(Self.lanes).compactMap { .init($0, now: now) }, before: before)
            }
        }

        static func decided(_ waits: [NativePurchaseWait], now: Date) -> [NativePurchaseWait] {
            waits.compactMap { wait in wait.decidedAt.map { (wait: wait, at: $0) } }
                .filter { $0.wait.outcome != .removed && now.timeIntervalSince($0.at) < recent }
                .sorted { $0.at > $1.at }
                .map(\.wait)
        }

        private static func placed(
            _ threads: [NativeWaitThread], before: [UUID: NativeWaitThread]
        ) -> [NativeWaitThread] {
            var lanes: [UUID: Int] = [:]
            guard threads.contains(where: { before[$0.id] != nil }) else {
                for (index, thread) in threads.enumerated() {
                    lanes[thread.id] = (2 * index + 1) * Self.lanes / (2 * threads.count)
                }
                return settled(threads, in: lanes)
            }
            var free = Set(0..<Self.lanes)
            let leaving = threads.filter { $0.decided && before[$0.id]?.decided == false }
            let staying = threads.filter { before[$0.id]?.decided == $0.decided }
            for thread in leaving + staying {
                guard let lane = before[thread.id]?.lane, free.remove(lane) != nil else { continue }
                lanes[thread.id] = lane
            }
            for thread in threads where lanes[thread.id] == nil {
                let wish = before[thread.id]?.lane ?? Self.lanes / 2
                guard let lane = free.min(by: { (abs($0 - wish), $0) < (abs($1 - wish), $1) }) else { break }
                free.remove(lane)
                lanes[thread.id] = lane
            }
            return settled(threads, in: lanes)
        }

        private static func settled(_ threads: [NativeWaitThread], in lanes: [UUID: Int]) -> [NativeWaitThread] {
            threads.compactMap { thread in
                guard let lane = lanes[thread.id] else { return nil }
                var thread = thread
                thread.lane = lane
                return thread
            }
        }
    }
#endif
