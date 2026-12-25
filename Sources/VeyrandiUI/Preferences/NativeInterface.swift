#if os(iOS)
    public import SwiftUI
    import UIKit
    public import VeyrandiApplication
    import VeyrandiPresentation

    private struct NativeInterfaceSessionKey: EnvironmentKey {
        static let defaultValue: NativeInterfaceSession? = nil
    }

    public extension EnvironmentValues {
        var nativeInterfaceSession: NativeInterfaceSession? {
            get { self[NativeInterfaceSessionKey.self] }
            set { self[NativeInterfaceSessionKey.self] = newValue }
        }
    }

    private struct NativeInterfaceModifier: ViewModifier {
        let session: NativeInterfaceSession?
        let opening: NativeInterfacePreferences?
        @Environment(\.locale) private var systemLocale
        @Environment(\.layoutDirection) private var systemDirection

        func body(content: Content) -> some View {
            let system = systemLocale.withFinancialMonths
            let preferences = session?.value ?? opening
            let locale = preferences?.displayLocale(overriding: system) ?? system
            let chosenDirection = preferences?.language == nil ? nil : LayoutDirection(of: locale)
            content
                .environment(\.nativeInterfaceSession, session)
                .environment(\.locale, locale)
                .environment(\.calendar, locale.calendar)
                .environment(\.layoutDirection, chosenDirection ?? systemDirection)
                .background {
                    NativeWindowDirection(direction: chosenDirection)
                        .frame(width: 0, height: 0)
                        .accessibilityHidden(true)
                }
        }
    }

    private struct NativeWindowDirection: UIViewRepresentable {
        let direction: LayoutDirection?

        func makeUIView(context: Context) -> NativeDirectionAnchorView {
            let view = NativeDirectionAnchorView()
            view.isUserInteractionEnabled = false
            view.direction = direction
            return view
        }

        func updateUIView(_ view: NativeDirectionAnchorView, context: Context) {
            view.direction = direction
        }
    }

    private final class NativeDirectionAnchorView: UIView {
        var direction: LayoutDirection? {
            didSet { applyDirection() }
        }

        override func didMoveToWindow() {
            super.didMoveToWindow()
            applyDirection()
        }

        private func applyDirection() {
            guard let window else { return }
            if let direction {
                window.traitOverrides.layoutDirection = direction == .rightToLeft ? .rightToLeft : .leftToRight
            } else if window.traitOverrides.contains(UITraitLayoutDirection.self) {
                window.traitOverrides.remove(UITraitLayoutDirection.self)
            }
        }
    }

    public extension View {
        @MainActor
        func nativeInterface(
            _ session: NativeInterfaceSession?, opening: NativeInterfacePreferences? = nil
        ) -> some View {
            modifier(NativeInterfaceModifier(session: session, opening: opening))
        }
    }
#endif
