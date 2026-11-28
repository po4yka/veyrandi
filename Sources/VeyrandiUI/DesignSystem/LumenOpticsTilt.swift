#if os(iOS) && DEBUG
    public import Foundation

    @MainActor
    public protocol LumenOpticsMotion: AnyObject {
        func start(_ sample: @escaping @MainActor (_ gravity: SIMD2<Double>, _ time: TimeInterval) -> Void)
        func stop()
    }

    @MainActor
    final class LumenOpticsTilt {
        private(set) var value = SIMD2<Double>.zero
        private let motion: (any LumenOpticsMotion)?
        private var rest: SIMD2<Double>?
        private var stamp: TimeInterval?
        private var filters = (x: LumenTiltFilter(), y: LumenTiltFilter())

        static let settle = 4.0
        static let limit = 0.5

        init(motion: (any LumenOpticsMotion)?) {
            self.motion = motion
        }

        func hold(_ tilt: SIMD2<Double>) {
            stop()
            value = tilt
        }

        func start() {
            motion?.start { [weak self] gravity, time in self?.take(gravity, at: time) }
        }

        func stop() {
            motion?.stop()
            rest = nil
            stamp = nil
            filters = (LumenTiltFilter(), LumenTiltFilter())
            value = .zero
        }

        private func take(_ gravity: SIMD2<Double>, at time: TimeInterval) {
            let interval = stamp.map { time - $0 } ?? 0
            stamp = time
            let still = rest ?? gravity
            let moved = still + (gravity - still) * min(interval / Self.settle, 1)
            rest = moved
            let bound = SIMD2(repeating: Self.limit)
            let lean = (gravity - moved).clamped(lowerBound: -bound, upperBound: bound)
            value = SIMD2(filters.x.next(lean.x, after: interval), filters.y.next(lean.y, after: interval))
        }
    }
#endif
