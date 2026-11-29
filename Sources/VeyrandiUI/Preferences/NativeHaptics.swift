public import SwiftUI

enum NativeHapticPolicy {
    nonisolated static func resultPlays(from old: Bool, to new: Bool) -> Bool { !old && new }

    nonisolated static func selectionPlays<Value: Equatable>(from old: Value?, to new: Value?) -> Bool {
        new != nil && new != old
    }
}

public extension EnvironmentValues {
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
    func nativeResultHaptic(_ feedback: SensoryFeedback, when result: Bool) -> some View {
        modifier(
            NativeHapticModifier(feedback: feedback, trigger: result, plays: NativeHapticPolicy.resultPlays(from:to:)))
    }

    func nativeChangeHaptic<Value: Equatable>(_ feedback: SensoryFeedback, on value: Value) -> some View {
        modifier(NativeHapticModifier(feedback: feedback, trigger: value, plays: { old, new in old != new }))
    }

    func nativeScrubHaptic<Value: Equatable>(_ selection: Value?) -> some View {
        modifier(
            NativeHapticModifier(
                feedback: .selection, trigger: selection,
                plays: { old, new in NativeHapticPolicy.selectionPlays(from: old, to: new) }))
    }
}
