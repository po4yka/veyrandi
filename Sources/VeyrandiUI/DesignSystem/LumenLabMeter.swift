#if os(iOS) && DEBUG
    import SwiftUI
    import UIKit

    enum LumenLabTiltSource: String, CaseIterable, Sendable {
        case off
        case still
        case sweep
        case device
    }

    public struct LumenLabMotion: Sendable {
        let start: @MainActor @Sendable (@escaping @MainActor @Sendable (Double) -> Void) -> Bool
        let stop: @MainActor @Sendable () -> Void

        public init(
            start: @escaping @MainActor @Sendable (@escaping @MainActor @Sendable (Double) -> Void) -> Bool,
            stop: @escaping @MainActor @Sendable () -> Void
        ) {
            self.start = start
            self.stop = stop
        }

        public static let none = LumenLabMotion(start: { _ in false }, stop: {})
    }

    @MainActor @Observable final class LumenLabTilt {
        private(set) var value = 0.0

        func start(_ motion: LumenLabMotion) {
            _ = motion.start { [weak self] roll in
                guard let self else { return }
                let target = min(max(roll / (.pi / 6), -1), 1)
                value += (target - value) * 0.18
            }
        }

        func stop(_ motion: LumenLabMotion) {
            motion.stop()
            value = 0
        }
    }

    struct LumenLabConditions: Equatable, Sendable {
        let thermalStart: Int
        let thermalEnd: Int
        let lowPower: Bool
    }

    struct LumenLabMeasurement: Codable, Equatable, Sendable {
        let name: String
        let seconds: Double
        let frames: Int
        let rate: Double
        let refresh: Double
        let medianMilliseconds: Double
        let p95Milliseconds: Double
        let longestMilliseconds: Double
        let hitches: Int
        let hitchMillisecondsPerSecond: Double
        let cpuShare: Double
        let thermalStart: Int
        let thermalEnd: Int
        let lowPower: Bool

        static func summary(
            name: String, intervals: [Double], expected: [Double], cpu: Double, conditions: LumenLabConditions
        ) -> LumenLabMeasurement {
            let seconds = max(intervals.reduce(0, +), 0.001)
            let sorted = intervals.sorted()
            let target = max(expected.sorted()[expected.count / 2], 0.001)
            let late = intervals.filter { $0 > target * 1.5 }
            return LumenLabMeasurement(
                name: name, seconds: seconds, frames: intervals.count, rate: Double(intervals.count) / seconds,
                refresh: 1 / target, medianMilliseconds: sorted[sorted.count / 2] * 1000,
                p95Milliseconds: sorted[min(sorted.count - 1, sorted.count * 95 / 100)] * 1000,
                longestMilliseconds: (sorted.last ?? 0) * 1000, hitches: late.count,
                hitchMillisecondsPerSecond: late.reduce(0) { $0 + ($1 - target) } * 1000 / seconds,
                cpuShare: cpu / seconds, thermalStart: conditions.thermalStart, thermalEnd: conditions.thermalEnd,
                lowPower: conditions.lowPower)
        }
    }

    @MainActor @Observable final class LumenLabMeter: NSObject {
        private(set) var result: LumenLabMeasurement?
        private(set) var running = false
        @ObservationIgnored private var link: CADisplayLink?
        @ObservationIgnored private var intervals: [Double] = []
        @ObservationIgnored private var expected: [Double] = []
        @ObservationIgnored private var last: CFTimeInterval?
        @ObservationIgnored private var name = ""
        @ObservationIgnored private var seconds = 0.0
        @ObservationIgnored private var cpuStart = 0.0
        @ObservationIgnored private var thermalStart = 0

        func start(name: String, seconds: Double) {
            guard !running else { return }
            (self.name, self.seconds, running, result) = (name, seconds, true, nil)
            (intervals, expected, last) = ([], [], nil)
            cpuStart = Self.cpuSeconds
            thermalStart = ProcessInfo.processInfo.thermalState.rawValue
            let link = CADisplayLink(target: self, selector: #selector(step))
            link.add(to: .main, forMode: .common)
            self.link = link
        }

        @objc private func step(_ link: CADisplayLink) {
            if let last {
                intervals.append(link.timestamp - last)
                expected.append(link.targetTimestamp - link.timestamp)
            }
            last = link.timestamp
            if intervals.reduce(0, +) >= seconds { finish() }
        }

        private func finish() {
            link?.invalidate()
            link = nil
            running = false
            guard !intervals.isEmpty else { return }
            let measurement = LumenLabMeasurement.summary(
                name: name, intervals: intervals, expected: expected, cpu: Self.cpuSeconds - cpuStart,
                conditions: LumenLabConditions(
                    thermalStart: thermalStart, thermalEnd: ProcessInfo.processInfo.thermalState.rawValue,
                    lowPower: ProcessInfo.processInfo.isLowPowerModeEnabled))
            result = measurement
            Self.save(measurement)
        }

        private static var cpuSeconds: Double {
            var usage = rusage()
            getrusage(RUSAGE_SELF, &usage)
            let user = Double(usage.ru_utime.tv_sec) + Double(usage.ru_utime.tv_usec) / 1_000_000
            let system = Double(usage.ru_stime.tv_sec) + Double(usage.ru_stime.tv_usec) / 1_000_000
            return user + system
        }

        private static func save(_ measurement: LumenLabMeasurement) {
            guard let folder = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else {
                return
            }
            let target = folder.appending(path: "LumenLab", directoryHint: .isDirectory)
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            do {
                try FileManager.default.createDirectory(at: target, withIntermediateDirectories: true)
                try encoder.encode(measurement).write(to: target.appending(path: measurement.name + ".json"))
            } catch {
                return
            }
        }
    }
#endif
