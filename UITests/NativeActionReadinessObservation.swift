import CoreGraphics
import XCUIAutomation

struct NativeActionReadinessSample {
    let ordinal: Int
    let started: Double
    var snapshotCompleted: Double?
    var hittableCompleted: Double?
    var windowFrameCompleted: Double?
    var keyboardExistenceCompleted: Double?
    var keyboardFrameCompleted: Double?
    var completed = 0.0
    var exists = false
    var snapshotFailed = false
    var enabled: Bool?
    var hittable: Bool?
    var frame: CGRect?
    var windowFrame: CGRect?
    var keyboardExists: Bool?
    var keyboardFrame: CGRect?
    var ready = false

    var description: String {
        "sample: \(ordinal); started: \(started); completed: \(completed); ready: \(ready); "
            + "exists: \(exists); snapshotFailed: \(snapshotFailed); enabled: \(String(describing: enabled)); "
            + "hittable: \(String(describing: hittable)); action: \(String(describing: frame)); "
            + "keyboardExists: \(String(describing: keyboardExists)); keyboard: \(String(describing: keyboardFrame)); "
            + "window: \(String(describing: windowFrame)); window query: \(String(describing: windowFrameCompleted)); "
            + "query completions: snapshot=\(String(describing: snapshotCompleted)), "
            + "hittable=\(String(describing: hittableCompleted)), "
            + "keyboardExists=\(String(describing: keyboardExistenceCompleted)), "
            + "keyboardFrame=\(String(describing: keyboardFrameCompleted))"
    }
}

@MainActor
final class NativeActionReadinessObservation {
    private let started = ContinuousClock.now
    private(set) var sampleCount = 0
    private(set) var samples: [NativeActionReadinessSample] = []

    var elapsed: Double {
        let parts = started.duration(to: .now).components
        return Double(parts.seconds) + Double(parts.attoseconds) / 1e18
    }

    func evaluate(_ action: XCUIElement, in app: XCUIApplication, requiresVisibleKeyboard: Bool) -> Bool {
        sampleCount += 1
        var sample = NativeActionReadinessSample(ordinal: sampleCount, started: elapsed)
        defer {
            sample.completed = elapsed
            if samples.count == 16 { samples.removeFirst() }
            samples.append(sample)
        }
        do {
            let snapshot = try action.snapshot()
            sample.snapshotCompleted = elapsed
            sample.exists = true
            sample.enabled = snapshot.isEnabled
            let frame = snapshot.frame
            sample.frame = frame
            guard sample.enabled == true else { return false }
            let window = app.windows.firstMatch.frame
            sample.windowFrame = window
            sample.windowFrameCompleted = elapsed
            guard !frame.isNull, !frame.isInfinite, !frame.isEmpty,
                [frame.minX, frame.minY, frame.maxX, frame.maxY].allSatisfy(\.isFinite), window.contains(frame)
            else { return false }
            let keyboard = app.keyboards.firstMatch
            let keyboardExists = keyboard.exists
            sample.keyboardExistenceCompleted = elapsed
            sample.keyboardExists = keyboardExists
            guard !requiresVisibleKeyboard || keyboardExists else { return false }
            if keyboardExists {
                let keyboardFrame = keyboard.frame
                sample.keyboardFrameCompleted = elapsed
                sample.keyboardFrame = keyboardFrame
                guard
                    ShellSetupReadiness.keyboardIsClear(
                        keyboardFrame, action: frame, window: window, requiresVisibleKeyboard: requiresVisibleKeyboard)
                else { return false }
            }
            sample.hittable = action.isHittable
            sample.hittableCompleted = elapsed
            sample.ready = sample.hittable == true && elapsed <= shellTimeout
            return sample.ready
        } catch {
            sample.snapshotCompleted = elapsed
            sample.snapshotFailed = true
            return false
        }
    }
}

struct NativeAXNode {
    let type: XCUIElement.ElementType
    let identifier: String
    let label: String
    let frame: CGRect
    let children: [NativeAXNode]

    @MainActor
    init(_ snapshot: any XCUIElementSnapshot) {
        type = snapshot.elementType
        identifier = snapshot.identifier
        label = snapshot.label
        frame = snapshot.frame
        children = snapshot.children.map(NativeAXNode.init)
    }

    var descendants: [NativeAXNode] { children.flatMap { [$0] + $0.descendants } }

    func all(_ type: XCUIElement.ElementType? = nil, _ identifier: String? = nil) -> [NativeAXNode] {
        descendants.filter { (type == nil || $0.type == type) && (identifier == nil || $0.identifier == identifier) }
    }

    func contains(_ type: XCUIElement.ElementType? = nil, _ identifier: String) -> Bool {
        !all(type, identifier).isEmpty
    }
}

@MainActor
extension XCUIApplication {
    var accessibilityTree: NativeAXNode? { (try? snapshot()).map(NativeAXNode.init) }
}
