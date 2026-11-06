public import SwiftUI

/// When a result plays its haptic (DESIGN.md section 10). Meaning never depends on it.
enum NativeHapticPolicy {
    /// A result plays once, when it becomes true.
    nonisolated static func resultPlays(from old: Bool, to new: Bool) -> Bool { !old && new }

    /// A scrub plays for each new value, and not when the selection ends.
    nonisolated static func selectionPlays<Value: Equatable>(from old: Value?, to new: Value?) -> Bool {
        new != nil && new != old
    }
}

public extension EnvironmentValues {
    /// The person's Haptics choice. The appearance session supplies it to the whole scene.
    @Entry var nativeHapticsEnabled = true
}

private struct NativeHapticModifier<Trigger: Equatable>: ViewModifier {
    let feedback: SensoryFeedback
    let trigger: Trigger
    let plays: (Trigger, Trigger) -> Bool
    @Environment(\.nativeHapticsEnabled) private var enabled

    func body(content: Content) -> some View {
        content.sensoryFeedback(feedback, trigger: trigger) { old, new in enabled && plays(old, new) }
    }
}

extension View {
    /// Plays `feedback` once when `result` becomes true: a durable save, or a blocked Save.
    func nativeResultHaptic(_ feedback: SensoryFeedback, when result: Bool) -> some View {
        modifier(
            NativeHapticModifier(feedback: feedback, trigger: result, plays: NativeHapticPolicy.resultPlays(from:to:)))
    }

    /// Plays the selection haptic while the person scrubs a chart.
    func nativeScrubHaptic<Value: Equatable>(_ selection: Value?) -> some View {
        modifier(
            NativeHapticModifier(
                feedback: .selection, trigger: selection,
                plays: { old, new in NativeHapticPolicy.selectionPlays(from: old, to: new) }))
    }
}
