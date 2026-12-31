#if os(iOS)
    import SwiftUI
    import VeyrandiCore

    struct NativeSavedRecordScroll: ViewModifier {
        let shows: (EntityID<LedgerEvent>) -> Bool
        @Environment(NativeRecordUndoNotice.self) private var notice: NativeRecordUndoNotice?
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.nativeRecordUndoBannerHeight) private var bannerHeight
        @State private var movedAfterSave: Int?

        private var target: EntityID<LedgerEvent>? {
            guard let notice, notice.message == .recordSaved, let record = notice.savedRecord,
                movedAfterSave != notice.token, shows(record)
            else { return nil }
            return record
        }

        func body(content: Content) -> some View {
            ScrollViewReader { proxy in
                content
                    .safeAreaPadding(.bottom, bannerHeight)
                    .onScrollPhaseChange { _, phase in
                        if phase == .interacting { movedAfterSave = notice?.token }
                    }
                    .onChange(of: target) { _, record in
                        guard let record else { return }
                        withAnimation(reduceMotion ? nil : Motion.settle()) { proxy.scrollTo(record) }
                    }
            }
        }
    }
#endif
