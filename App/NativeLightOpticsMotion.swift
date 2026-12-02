import CoreMotion
import UIKit
import VeyrandiUI

@MainActor
final class NativeLightOpticsMotion: LumenOpticsMotion {
    static let shared = NativeLightOpticsMotion()
    private lazy var manager = CMMotionManager()
    private var samples: [ObjectIdentifier: Sample] = [:]

    private var orientation: UIInterfaceOrientation {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        let scene = scenes.first { $0.activationState == .foregroundActive } ?? scenes.first
        return scene?.effectiveGeometry.interfaceOrientation ?? .portrait
    }

    func start(_ owner: ObjectIdentifier, sample: @escaping Sample) {
        samples[owner] = sample
        guard manager.isDeviceMotionAvailable, !manager.isDeviceMotionActive else { return }
        manager.deviceMotionUpdateInterval = 1.0 / 60.0
        manager.startDeviceMotionUpdates(to: .main) { [weak self] motion, _ in
            guard let motion else { return }
            let gravity = SIMD3(motion.gravity.x, motion.gravity.y, motion.gravity.z)
            let time = motion.timestamp
            MainActor.assumeIsolated {
                guard let self else { return }
                let orientation = self.orientation
                self.samples.values.forEach { $0(gravity, orientation, time) }
            }
        }
    }

    func stop(_ owner: ObjectIdentifier) {
        samples[owner] = nil
        if samples.isEmpty, manager.isDeviceMotionActive { manager.stopDeviceMotionUpdates() }
    }
}
