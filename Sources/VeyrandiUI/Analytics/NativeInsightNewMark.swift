#if os(iOS)
    import Foundation
    import SwiftUI

    /// An insight that Analytics marks New until its page opens in this space.
    enum NativeInsight: String {
        case work
        case subscriptions

        /// The opened state belongs to one space on this device; a new space starts with every insight new.
        func openedKey(spaceID: UUID) -> String { "native.insight.opened.\(spaceID.uuidString).\(rawValue)" }
    }

    /// The word New after the title of an unopened insight. VoiceOver reads it with the row.
    struct NativeInsightNewMark: View {
        @AppStorage private var opened: Bool

        init(_ insight: NativeInsight, spaceID: UUID) {
            _opened = AppStorage(wrappedValue: false, insight.openedKey(spaceID: spaceID))
        }

        var body: some View {
            if !opened {
                Text.shell("New").font(.footnote.weight(.semibold)).foregroundStyle(OverviewColors.secondaryLabel)
            }
        }
    }

    extension View {
        /// Marks the insight opened when its page shows.
        func nativeOpensInsight(_ insight: NativeInsight, spaceID: UUID) -> some View {
            onAppear { UserDefaults.standard.set(true, forKey: insight.openedKey(spaceID: spaceID)) }
        }
    }
#endif
