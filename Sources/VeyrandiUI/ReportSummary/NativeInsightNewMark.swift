#if os(iOS)
    import Foundation
    import SwiftUI

    enum NativeInsight: String {
        case work
        case subscriptions

        func openedKey(spaceID: UUID) -> String { "native.insight.opened.\(spaceID.uuidString).\(rawValue)" }
    }

    struct NativeInsightNewMark: View {
        @Environment(\.nativeDevicePreferences) private var preferences
        let insight: NativeInsight
        let spaceID: UUID

        init(_ insight: NativeInsight, spaceID: UUID) {
            self.insight = insight
            self.spaceID = spaceID
        }

        var body: some View {
            if preferences.value(Bool.self, forKey: insight.openedKey(spaceID: spaceID)) != true {
                Text.shell("New").font(Font.allo(.footnote, weight: .medium)).foregroundStyle(
                    OverviewColors.secondaryLabel)
            }
        }
    }

    private struct NativeOpensInsight: ViewModifier {
        @Environment(\.nativeDevicePreferences) private var preferences
        let insight: NativeInsight
        let spaceID: UUID

        func body(content: Content) -> some View {
            content.onAppear {
                let key = insight.openedKey(spaceID: spaceID)
                if preferences.value(Bool.self, forKey: key) != true { preferences.set(true, forKey: key) }
            }
        }
    }

    extension View {
        func nativeOpensInsight(_ insight: NativeInsight, spaceID: UUID) -> some View {
            modifier(NativeOpensInsight(insight: insight, spaceID: spaceID))
        }
    }
#endif
