import Foundation
import XCUIAutomation

/// Requires both original menu elements to disappear within one shared native wait budget.
@MainActor
final class ShellMenuClosureObservation {
    private let started = ContinuousClock.now
    private var samples: [String] = []

    func waitForClosure(item: XCUIElement, popup: XCUIElement, timeout: TimeInterval) -> Bool {
        guard timeout.isFinite, timeout > 0 else {
            samples.append("Both original elements unobserved: invalid wait budget.")
            return false
        }
        let deadline = started.advanced(by: .seconds(timeout))
        var results: [Bool] = []
        for (role, element) in [("item", item), ("popup", popup)] {
            let began = ContinuousClock.now
            let remaining = seconds(began.duration(to: deadline))
            let elapsed = seconds(started.duration(to: began))
            guard remaining > 0 else {
                samples.append(
                    "\(role); started: \(elapsed); remaining: \(remaining); completed: nil; "
                        + "raw: nil; observed: false; accepted: false")
                results.append(false)
                continue
            }
            let raw = element.waitForNonExistence(timeout: remaining)
            let ended = ContinuousClock.now
            let timely = ended <= deadline
            samples.append(
                "\(role); started: \(elapsed); remaining: \(remaining); "
                    + "completed: \(seconds(started.duration(to: ended))); raw: \(raw); "
                    + "observed: true; timely: \(timely); accepted: \(raw && timely)")
            results.append(raw && timely)
        }
        return results.count == 2 && results.allSatisfy { $0 }
    }

    var report: String { samples.joined(separator: "\n") }

    private func seconds(_ duration: Duration) -> TimeInterval {
        let parts = duration.components
        return Double(parts.seconds) + Double(parts.attoseconds) / 1e18
    }
}
