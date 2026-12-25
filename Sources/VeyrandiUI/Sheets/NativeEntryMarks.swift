#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiPresentation

    struct NativeManualMethod: View {
        let mode: NativeEntryMode
        let action: () -> Void
        @Environment(\.nativePalette) private var palette
        @Environment(\.dynamicTypeSize) private var textSize
        @Environment(\.verticalSizeClass) private var height
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @Environment(\.colorScheme) private var scheme

        private var quick: Bool { mode == .amountFirst }
        private var title: LocalizedStringKey { quick ? "Quick entry" : "Full form" }
        private var detail: LocalizedStringKey { quick ? "Amount first" : "Type and account" }

        var body: some View {
            Button(action: action) {
                VStack(alignment: .leading, spacing: 4) {
                    if textSize < .xxLarge, height != .compact {
                        example.frame(height: 36).padding(.bottom, 4).accessibilityHidden(true)
                    }
                    Text.shell(title).font(Font.allo(.body, weight: .medium))
                    Text.shell(detail).font(Font.allo(.footnote))
                        .foregroundStyle(scheme == .dark ? Color.primary : Lumen.secondaryInk)
                }
                .foregroundStyle(scheme == .dark ? Color.primary : ShellTint.color(for: palette))
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
                .lumenCard(padding: 12)
            }
            .buttonStyle(.lumenPress)
            .accessibilityElement(children: .ignore)
            .accessibilityAddTraits(.isButton)
            .accessibilityLabel(Text.shell(title))
            .accessibilityHint(Text.shell(detail))
        }

        private var sampleAmount: String {
            (Decimal(2450) / 100).formatted(.number.precision(.fractionLength(2)).locale(locale))
        }

        @ViewBuilder private var example: some View {
            if quick {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 4) {
                        Text(verbatim: hidden ? "••••" : sampleAmount)
                            .font(Lumen.figureFont(22, weight: .semibold, relativeTo: .body))
                            .lineLimit(1).minimumScaleFactor(0.75)
                        Capsule().frame(width: 2, height: 21)
                    }
                    Capsule().frame(height: 1).opacity(0.45)
                }
            } else {
                VStack(spacing: 4) {
                    sampleRow("Type", width: 28)
                    sampleRow("Account", width: 44)
                }
            }
        }

        private func sampleRow(_ label: LocalizedStringKey, width: CGFloat) -> some View {
            HStack(spacing: 8) {
                Text.shell(label).font(Font.allo(.footnote)).lineLimit(1)
                Spacer(minLength: 0)
                Capsule().frame(maxWidth: width, maxHeight: 4).opacity(0.5)
            }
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
