#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiPresentation

    struct NativeManualMethod: View {
        let action: () -> Void
        @Environment(\.nativePalette) private var palette
        @Environment(\.colorScheme) private var scheme

        var body: some View {
            Button(action: action) {
                Text.shell("By hand").font(Font.allo(.body, weight: .medium))
                    .foregroundStyle(scheme == .dark ? Color.primary : ShellTint.color(for: palette))
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                    .lumenCard(padding: 12)
            }
            .buttonStyle(.lumenPress)
        }
    }

    struct NativeSavedMark: View {
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @State private var complete = false

        var body: some View {
            Check(progress: complete || reduceMotion ? 1 : 0)
                .stroke(Color.primary, style: StrokeStyle(lineWidth: 5, lineCap: .round, lineJoin: .round))
                .frame(width: 54, height: 44)
                .accessibilityHidden(true)
                .onAppear {
                    withAnimation(reduceMotion ? nil : Motion.settle(Motion.long)) { complete = true }
                }
        }

        private struct Check: Shape {
            var progress: CGFloat
            var animatableData: CGFloat {
                get { progress }
                set { progress = newValue }
            }

            func path(in rect: CGRect) -> Path {
                var path = Path()
                path.move(to: CGPoint(x: rect.minX, y: rect.midY))
                path.addLine(to: CGPoint(x: rect.width * 0.36, y: rect.midY + rect.height * 0.42 * progress))
                path.addLine(to: CGPoint(x: rect.maxX, y: rect.midY - rect.height * 0.42 * progress))
                return path
            }
        }
    }
#endif
