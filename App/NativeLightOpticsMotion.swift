import CoreMotion
import VeyrandiUI

@MainActor
final class NativeLightOpticsMotion: LumenOpticsMotion {
    static let shared = NativeLightOpticsMotion()
    private lazy var manager = CMMotionManager()
    private var samples: [ObjectIdentifier: @MainActor (SIMD3<Double>, TimeInterval) -> Void] = [:]

    func start(_ owner: ObjectIdentifier, sample: @escaping @MainActor (SIMD3<Double>, TimeInterval) -> Void) {
        samples[owner] = sample
        guard manager.isDeviceMotionAvailable, !manager.isDeviceMotionActive else { return }
        manager.deviceMotionUpdateInterval = 1.0 / 60.0
        manager.startDeviceMotionUpdates(to: .main) { [weak self] motion, _ in
            guard let motion else { return }
            let gravity = SIMD3(motion.gravity.x, motion.gravity.y, motion.gravity.z)
            let time = motion.timestamp
            MainActor.assumeIsolated { self?.samples.values.forEach { $0(gravity, time) } }
        }
    }

    func stop(_ owner: ObjectIdentifier) {
        samples[owner] = nil
        if samples.isEmpty, manager.isDeviceMotionActive { manager.stopDeviceMotionUpdates() }
    }
}
