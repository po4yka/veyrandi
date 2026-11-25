#if os(iOS)
    import Foundation
    import SwiftUI

    enum NativeInsight: String {
        case work
        case subscriptions

        func openedKey(spaceID: UUID) -> String { "native.insight.opened.\(spaceID.uuidString).\(rawValue)" }
    }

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
        func nativeOpensInsight(_ insight: NativeInsight, spaceID: UUID) -> some View {
            onAppear { UserDefaults.standard.set(true, forKey: insight.openedKey(spaceID: spaceID)) }
        }
    }
#endif
