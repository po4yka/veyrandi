#if os(iOS)
    import SwiftUI

    struct NativeDraftCancellation: ViewModifier {
        let fields: () -> [AnyHashable]
        let busy: Bool
        let dismiss: DismissAction
        var prepare: () -> Void = {}
        @State private var initial: [AnyHashable]?
        @State private var discard = false

        private var changed: Bool { initial.map { $0 != fields() } ?? false }

        func body(content: Content) -> some View {
            content
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button {
                            if changed { discard = true } else { dismiss() }
                        } label: {
                            Text.shell("Cancel")
                        }
                        .frame(minHeight: 44).contentShape(Rectangle())
                        .disabled(busy)
                    }
                }
                .onAppear {
                    guard initial == nil else { return }
                    prepare()
                    initial = fields()
                }
                .interactiveDismissDisabled(busy || changed)
                .alert(Text.shell("Discard these changes?"), isPresented: $discard) {
                    Button(role: .destructive) {
                        if !busy { dismiss() }
                    } label: {
                        Text.shell("Discard changes")
                    }
                    Button(role: .cancel) {
                    } label: {
                        Text.shell("Keep editing")
                    }
                }
        }
    }
#endif
