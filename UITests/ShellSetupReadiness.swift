import CoreGraphics
import XCTest

/// Setup uses one AX tree for each placement or readiness evaluation.
@MainActor
final class ShellSetupReadiness {
    private let identifier: String
    private let requiresEnabled: Bool
    private let requiresVisibleKeyboard: Bool
    private let usesHardwareInput: Bool
    private let started = ContinuousClock.now
    private var sampleCount = 0
    private var samples: [ShellSetupReadinessSample] = []

    init(
        identifier: String, requiresEnabled: Bool, requiresVisibleKeyboard: Bool = false,
        usesHardwareInput: Bool = false
    ) {
        self.identifier = identifier
        self.requiresEnabled = requiresEnabled
        self.requiresVisibleKeyboard = requiresVisibleKeyboard
        self.usesHardwareInput = usesHardwareInput
    }

    private var elapsed: Double {
        let parts = started.duration(to: .now).components
        return Double(parts.seconds) + Double(parts.attoseconds) / 1e18
    }

    func evaluate(in app: XCUIApplication) -> Bool {
        sampleCount += 1
        var sample = ShellSetupReadinessSample(ordinal: sampleCount, started: elapsed)
        defer {
            sample.completed = elapsed
            if samples.count == 16 { samples.removeFirst() }
            samples.append(sample)
        }
        guard ["native.setup.continue", "native.setup.save"].contains(identifier) else { return false }
        do {
            let tree = try app.snapshot()
            sample.snapshotCompleted = elapsed
            guard collect(tree, into: &sample), !requiresEnabled || sample.enabled == true,
                elapsed <= shellTimeout
            else { return false }
            if requiresEnabled {
                sample.hittable = app.buttons[identifier].isHittable
                sample.hittableCompleted = elapsed
                guard sample.hittable == true else { return false }
            }
            sample.ready = elapsed <= shellTimeout
            return sample.ready
        } catch {
            sample.snapshotCompleted = elapsed
            sample.snapshotFailed = true
            return false
        }
    }

    func retain(result: XCTWaiter.Result, name: String, in test: XCTestCase) {
        let attachment = XCTAttachment(
            string:
                "action: \(identifier); requires enabled: \(requiresEnabled); "
                + "requires visible keyboard: \(requiresVisibleKeyboard); waiter: \(result.rawValue); "
                + "returned: \(elapsed); evaluations: \(sampleCount); retained last: \(samples.count)\n"
                + samples.map(\.description).joined(separator: "\n"))
        attachment.name = name
        attachment.lifetime = .keepAlways
        test.add(attachment)
    }

    private func collect(_ tree: any XCUIElementSnapshot, into sample: inout ShellSetupReadinessSample) -> Bool {
        let matches: (any XCUIElementSnapshot) -> Bool = {
            $0.elementType == .button && $0.identifier == self.identifier
        }
        let actions = tree.allDescendants.filter(matches)
        sample.actionCount = actions.count
        guard actions.count == 1, let action = actions.first else { return false }
        sample.enabled = action.isEnabled
        sample.actionFrame = action.frame
        let windows = tree.chain(toFirst: matches).filter { $0.elementType == .window }
        sample.windowCount = windows.count
        guard windows.count == 1, let window = windows.first else { return false }
        sample.windowFrame = window.frame
        let keyboards = keyboardRoots(in: tree)
        sample.keyboardFrames = keyboards.map(\.frame)
        guard Self.valid(window.frame), Self.valid(action.frame), window.frame.contains(action.frame),
            keyboards.count <= 1, !requiresVisibleKeyboard || keyboards.count == 1
        else {
            return false
        }
        if let keyboard = keyboards.first {
            let frame = keyboard.frame
            let hardware =
                usesHardwareInput && !requiresVisibleKeyboard && Self.valid(frame)
                && !window.frame.intersects(frame)
            guard
                hardware
                    || Self.keyboardIsClear(
                        frame, action: action.frame, window: window.frame,
                        requiresVisibleKeyboard: requiresVisibleKeyboard)
            else { return false }
        }
        return true
    }

    private func keyboardRoots(in node: any XCUIElementSnapshot) -> [any XCUIElementSnapshot] {
        if node.elementType == .keyboard { return [node] }
        return node.children.flatMap { keyboardRoots(in: $0) }
    }

    /// An empty native keyboard root cannot cover pixels, but must remain inside the closed window bounds.
    static func keyboardIsClear(
        _ keyboard: CGRect, action: CGRect, window: CGRect, requiresVisibleKeyboard: Bool = false
    ) -> Bool {
        guard valid(window), valid(action), window.contains(action), !keyboard.isNull, !keyboard.isInfinite,
            keyboard.size.width >= 0, keyboard.size.height >= 0,
            [
                keyboard.origin.x, keyboard.origin.y, keyboard.size.width, keyboard.size.height,
                keyboard.maxX, keyboard.maxY,
            ].allSatisfy(\.isFinite)
        else { return false }
        if keyboard.size.width == 0 || keyboard.size.height == 0 {
            guard !requiresVisibleKeyboard else { return false }
            return keyboard.origin.x >= window.minX && keyboard.maxX <= window.maxX
                && keyboard.origin.y >= window.minY && keyboard.maxY <= window.maxY
        }
        return window.contains(keyboard) && action.maxY <= keyboard.minY
    }

    private static func valid(_ frame: CGRect) -> Bool {
        !frame.isNull && !frame.isInfinite && frame.size.width > 0 && frame.size.height > 0
            && [frame.origin.x, frame.origin.y, frame.size.width, frame.size.height, frame.maxX, frame.maxY]
                .allSatisfy(\.isFinite)
    }
}

private struct ShellSetupReadinessSample {
    let ordinal: Int
    let started: Double
    var snapshotCompleted: Double?
    var hittableCompleted: Double?
    var completed = 0.0
    var snapshotFailed = false
    var actionCount: Int?
    var enabled: Bool?
    var actionFrame: CGRect?
    var windowCount: Int?
    var windowFrame: CGRect?
    var keyboardFrames: [CGRect]?
    var hittable: Bool?
    var ready = false

    var description: String {
        "sample: \(ordinal); started: \(started); snapshot completed: \(String(describing: snapshotCompleted)); "
            + "hittable completed: \(String(describing: hittableCompleted)); completed: \(completed); ready: \(ready); "
            + "snapshot failed: \(snapshotFailed); action count: \(String(describing: actionCount)); "
            + "enabled: \(String(describing: enabled)); action: \(String(describing: actionFrame)); "
            + "window count: \(String(describing: windowCount)); window: \(String(describing: windowFrame)); "
            + "keyboard roots: \(String(describing: keyboardFrames)); hittable: \(String(describing: hittable))"
    }
}

@MainActor
extension XCTestCase {
    func waitForNativeSetupAction(
        _ identifier: String, in app: XCUIApplication, requiresVisibleKeyboard: Bool = false
    ) async -> Bool {
        let observation = ShellSetupReadiness(
            identifier: identifier, requiresEnabled: true, requiresVisibleKeyboard: requiresVisibleKeyboard)
        let predicate = NSPredicate { _, _ in
            MainActor.assumeIsolated { observation.evaluate(in: app) }
        }
        let expectation = XCTNSPredicateExpectation(predicate: predicate, object: nil)
        let result = await XCTWaiter.fulfillment(of: [expectation], timeout: shellTimeout)
        observation.retain(result: result, name: "Native setup action same-evaluation readiness", in: self)
        return result == .completed
    }
}
