#if os(iOS)
    import SwiftUI
    import VeyrandiCore

    struct NativeSavedRowMark: ViewModifier {
        let record: EntityID<LedgerEvent>
        @Environment(NativeRecordUndoNotice.self) private var notice: NativeRecordUndoNotice?
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.nativePalette) private var palette
        @State private var expired: Int?

        private var token: Int? {
            guard let notice, notice.message == .recordSaved, notice.savedRecord == record else { return nil }
            return notice.token
        }

        private var shown: Bool { token != nil && token != expired }

        func body(content: Content) -> some View {
            content
                .overlay(alignment: .leading) {
                    if shown {
                        Capsule()
                            .fill(ShellTint.color(for: palette))
                            .frame(width: 3)
                            .padding(.vertical, 8)
                            .offset(x: -10)
                            .transition(.opacity)
                            .accessibilityHidden(true)
                    }
                }
                .animation(reduceMotion ? nil : Motion.fade, value: shown)
                .task(id: token) {
                    guard let token else { return }
                    try? await Task.sleep(for: .seconds(6))
                    guard !Task.isCancelled else { return }
                    expired = token
                }
        }
    }
#endif
