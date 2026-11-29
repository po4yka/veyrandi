#if DEBUG
    import CoreMotion
    import VeyrandiUI

    @MainActor
    final class NativeLightOpticsMotion: LumenOpticsMotion {
        private lazy var manager = CMMotionManager()

        func start(_ sample: @escaping @MainActor (SIMD3<Double>, TimeInterval) -> Void) {
            guard manager.isDeviceMotionAvailable, !manager.isDeviceMotionActive else { return }
            manager.deviceMotionUpdateInterval = 1.0 / 60.0
            manager.startDeviceMotionUpdates(to: .main) { motion, _ in
                guard let motion else { return }
                let gravity = SIMD3(motion.gravity.x, motion.gravity.y, motion.gravity.z)
                let time = motion.timestamp
                MainActor.assumeIsolated { sample(gravity, time) }
            }
        }

        func stop() {
            if manager.isDeviceMotionActive { manager.stopDeviceMotionUpdates() }
        }
    }
#endif
