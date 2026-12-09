#if os(iOS)
    public import UIKit

    @MainActor
    public protocol LumenOpticsMotion: AnyObject {
        typealias Sample =
            @MainActor (
                _ gravity: SIMD3<Double>, _ orientation: UIInterfaceOrientation, _ time: TimeInterval
            ) -> Void

        func start(_ owner: ObjectIdentifier, sample: @escaping Sample)
        func stop(_ owner: ObjectIdentifier)
    }

    struct LumenOpticsMoment: Sendable {
        var tilt = SIMD2<Double>.zero
        var touch = SIMD4<Double>.zero
    }

    @MainActor
    final class LumenOpticsResponses {
        var motion: (any LumenOpticsMotion)?
        private var tilt = SIMD2<Double>.zero
        private var rest: SIMD2<Double>?
        private var stamp: TimeInterval?
        private var filters = (x: LumenTiltFilter(), y: LumenTiltFilter())
        private var touch: (point: SIMD2<Double>, start: Date)?
        private var profile: (query: LumenOpticsProfile.Query, values: [Float])?
        var heldTouch: SIMD4<Double>?
        var isOn = true

        static let settle = 4.0
        static let limit = 0.5
        static let ring = 2.0

        func update(motion: (any LumenOpticsMotion)?, isOn: Bool, running: Bool) {
            self.motion = motion
            self.isOn = isOn
            if running { start() } else { stop() }
        }

        init(motion: (any LumenOpticsMotion)?) {
            self.motion = motion
        }

        func moment(at date: Date) -> LumenOpticsMoment {
            var moment = LumenOpticsMoment(tilt: tilt)
            #if DEBUG
                if let period = LumenLaunchArgument.tiltPeriod {
                    moment.tilt.x *= sin(2 * .pi * date.timeIntervalSinceReferenceDate / period)
                }
            #endif
            if let heldTouch {
                moment.touch = heldTouch
            } else if let touch {
                let age = date.timeIntervalSince(touch.start)
                if age >= 0, age < Self.ring { moment.touch = SIMD4(touch.point.x, touch.point.y, age, 1) }
            }
            return moment
        }

        func profile(_ query: LumenOpticsProfile.Query) -> [Float] {
            if let profile, profile.query == query { return profile.values }
            let values = LumenOpticsProfile.values(query)
            profile = (query, values)
            return values
        }

        func touched(at point: SIMD2<Double>) {
            guard isOn else { return }
            touch = (point, Date())
        }

        func hold(_ tilt: SIMD2<Double>) {
            stop()
            self.tilt = tilt
        }

        func start() {
            guard isOn else { return stop() }
            motion?.start(ObjectIdentifier(self)) { [weak self] gravity, orientation, time in
                self?.take(Self.turned(gravity, to: orientation), at: time)
            }
        }

        static func turned(_ gravity: SIMD3<Double>, to orientation: UIInterfaceOrientation) -> SIMD3<Double> {
            switch orientation {
            case .landscapeRight: SIMD3(-gravity.y, gravity.x, gravity.z)
            case .portraitUpsideDown: SIMD3(-gravity.x, -gravity.y, gravity.z)
            case .landscapeLeft: SIMD3(gravity.y, -gravity.x, gravity.z)
            default: gravity
            }
        }

        func stop() {
            motion?.stop(ObjectIdentifier(self))
            rest = nil
            stamp = nil
            filters = (LumenTiltFilter(), LumenTiltFilter())
            tilt = .zero
        }

        private func take(_ gravity: SIMD3<Double>, at time: TimeInterval) {
            let interval = stamp.map { time - $0 } ?? 0
            stamp = time
            let angles = LumenTiltAngle.angles(gravity: gravity)
            let still = rest ?? angles
            let moved = still + LumenTiltAngle.lean(from: still, to: angles) * min(interval / Self.settle, 1)
            rest = moved
            let bound = SIMD2(repeating: Self.limit)
            let lean = LumenTiltAngle.lean(from: moved, to: angles).clamped(lowerBound: -bound, upperBound: bound)
            tilt = SIMD2(filters.x.next(lean.x, after: interval), filters.y.next(lean.y, after: interval))
        }
    }
#endif
