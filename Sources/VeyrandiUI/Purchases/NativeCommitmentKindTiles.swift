#if os(iOS)
    import SwiftUI
    import VeyrandiPresentation

    enum NativeCommitmentKind: String, CaseIterable, Identifiable {
        case cap, wait

        var id: Self { self }
        var title: LocalizedStringKey { self == .cap ? "Category cap" : "Wait before buying" }
    }

    struct NativeCommitmentKindTiles: View {
        var selection: NativeCommitmentKind?
        let identifier: String
        let choose: (NativeCommitmentKind) -> Void
        @Environment(\.dynamicTypeSize) private var textSize

        var body: some View {
            let layout =
                textSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(spacing: 12)) : AnyLayout(HStackLayout(alignment: .top, spacing: 12))
            layout {
                ForEach(NativeCommitmentKind.allCases) { kind in
                    Button {
                        choose(kind)
                    } label: {
                        VStack(alignment: .leading, spacing: 12) {
                            NativeCommitmentKindFigure(kind: kind, selected: selection == kind)
                            Text.shell(kind.title).font(Font.allo(.subheadline, weight: .medium))
                                .multilineTextAlignment(.leading)
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                    }
                    .buttonStyle(NativeCommitmentTileStyle(selected: selection == kind))
                    .accessibilityAddTraits(selection == kind ? .isSelected : [])
                    .accessibilityIdentifier("\(identifier).\(kind.rawValue)")
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            .padding(.vertical, 4)
        }
    }

    private struct NativeCommitmentTileStyle: ButtonStyle {
        let selected: Bool
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.isEnabled) private var isEnabled

        func makeBody(configuration: Configuration) -> some View {
            let shape = RoundedRectangle(cornerRadius: Lumen.innerRadius, style: .continuous)
            configuration.label
                .foregroundStyle(isEnabled ? AnyShapeStyle(Color.primary) : AnyShapeStyle(.tertiary))
                .padding(12)
                .background(.fill.tertiary, in: shape)
                .overlay { shape.strokeBorder(.tint, lineWidth: 2).opacity(selected ? 1 : 0) }
                .contentShape(shape)
                .scaleEffect(configuration.isPressed && !reduceMotion ? 0.97 : 1)
                .animation(Motion.settle(Motion.fast), value: configuration.isPressed)
                .animation(Motion.settle(Motion.fast), value: selected)
        }
    }

    private struct NativeCommitmentKindFigure: View {
        let kind: NativeCommitmentKind
        let selected: Bool
        @State private var plays = 0
        @CommitmentThread private var paint
        @Environment(\.nativePalette) private var palette
        @Environment(\.accessibilityReduceMotion) private var reduceMotion

        var body: some View {
            KeyframeAnimator(initialValue: 1.0, trigger: plays) { front in
                figure(front)
            } keyframes: { _ in
                MoveKeyframe(0)
                LinearKeyframe(1, duration: Motion.seconds(Motion.lumenDuration), timingCurve: Motion.unitCurve)
            }
            .accessibilityHidden(true)
            .onChange(of: selected) { _, chosen in
                if chosen, !reduceMotion { plays += 1 }
            }
        }

        @ViewBuilder private func figure(_ front: Double) -> some View {
            switch kind {
            case .cap:
                NativeCommitmentGaugeDrawing(
                    spent: selected ? 0.7 * front : 0, forecast: 0, limit: 1, next: 1, paint: paint,
                    negative: OverviewColors(palette: palette).negative)
            case .wait:
                NativeCommitmentWaitDrawing(ticks: 8, waiting: selected ? [4 / 7 * front] : [], paint: paint)
            }
        }
    }
#endif
