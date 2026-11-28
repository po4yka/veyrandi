#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeUnitSwitch: View {
        @Environment(ShellState.self) private var shell: ShellState?
        @Environment(\.nativeLifeTime) private var lifeTime
        @Environment(\.nativeCurrencySession) private var currency
        @Environment(\.nativePurchases) private var purchases
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.colorSchemeContrast) private var contrast
        @State private var selectingBasis = false
        @State private var center = CGPoint.zero
        @Namespace private var thumb

        var body: some View {
            if let shell {
                let life = shell.lifeTimeUnit && lifeTime != nil
                HStack(spacing: 0) {
                    Button {
                        select(false, shell)
                    } label: {
                        segment(moneyGlyph, selected: !life)
                    }
                    Button {
                        select(true, shell)
                    } label: {
                        segment("hourglass", selected: life)
                    }
                }
                .buttonStyle(.plain)
                .padding(4)
                .lumenFloating(.line)
                .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text.shell("Display unit"))
                .accessibilityValue(life ? Text.shell("Time") : Text.shell("Money"))
                .accessibilityAddTraits(.isButton)
                .accessibilityAction { select(!life, shell) }
                .accessibilityShowsLargeContentViewer {
                    Label {
                        life ? Text.shell("Time") : Text.shell("Money")
                    } icon: {
                        Image(systemName: life ? "hourglass" : moneyGlyph)
                    }
                }
                .accessibilityIdentifier("shell.unitSwitch")
                .onGeometryChange(for: CGPoint.self) {
                    let frame = $0.frame(in: .global)
                    return CGPoint(x: frame.midX, y: frame.midY)
                } action: {
                    center = $0
                }
                .sheet(isPresented: $selectingBasis) { basisSheet(shell) }
            }
        }

        @ViewBuilder private func basisSheet(_ shell: ShellState) -> some View {
            if let purchases {
                NavigationStack {
                    NativeEarningBasisPage(session: purchases) {
                        selectingBasis = false
                        shell.unitRingOrigin = center
                        shell.unitRingStarted = Date()
                        shell.lifeTimeUnit = true
                    }
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button(role: .close) { selectingBasis = false }
                                .accessibilityIdentifier("shell.unitSwitch.basis.close")
                        }
                    }
                }
            }
        }

        private var moneyGlyph: String {
            switch currency?.value?.reportingCurrency?.code {
            case "EUR": "eurosign"
            case "USD": "dollarsign"
            case "RUB": "rublesign"
            case "GBP": "sterlingsign"
            case "GEL": "larisign"
            case "JPY", "CNY": "yensign"
            default: "banknote"
            }
        }

        private func segment(_ name: String, selected: Bool) -> some View {
            Image(systemName: name).font(.subheadline.weight(.semibold))
                .foregroundStyle(selected ? Color.primary : Lumen.secondaryInk)
                .frame(width: 44, height: 36)
                .background {
                    if selected {
                        Capsule().fill(Color.primary.opacity(contrast == .increased ? 0.24 : 0.12))
                            .overlay {
                                if contrast == .increased { Capsule().strokeBorder(Color.primary, lineWidth: 1.5) }
                            }
                            .matchedGeometryEffect(id: "thumb", in: thumb)
                    }
                }
                .contentShape(.rect)
        }

        private func select(_ life: Bool, _ shell: ShellState) {
            guard life != (shell.lifeTimeUnit && lifeTime != nil) else { return }
            guard !life || lifeTime != nil else {
                selectingBasis = purchases != nil
                return
            }
            shell.unitRingOrigin = center
            shell.unitRingStarted = Date()
            withAnimation(reduceMotion ? Motion.fade : Motion.select) { shell.lifeTimeUnit = life }
        }
    }

    struct NativeUnitRing: View {
        let state: ShellState
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.amountsHidden) private var hidden
        @State private var progress: Double?

        var body: some View {
            GeometryReader { proxy in
                if let progress, let origin = state.unitRingOrigin {
                    let frame = proxy.frame(in: .global)
                    LumenUnitRingBand(
                        progress: progress, center: CGPoint(x: origin.x - frame.minX, y: origin.y - frame.minY),
                        reach: LumenUnitRingBand.reach(from: origin, in: frame))
                }
            }
            .onGeometryChange(for: CGRect.self) {
                $0.frame(in: .global)
            } action: {
                state.unitRingFrame = $0
            }
            .ignoresSafeArea()
            .allowsHitTesting(false)
            .accessibilityHidden(true)
            .sensoryFeedback(.impact(weight: .medium), trigger: state.lifeTimeUnit)
            .onChange(of: state.lifeTimeUnit) { _, life in
                guard !reduceMotion, !hidden, !ProcessInfo.processInfo.isLowPowerModeEnabled else { return }
                progress = life ? 0 : 1
                withAnimation(Motion.lumen) {
                    progress = life ? 1 : 0
                } completion: {
                    progress = nil
                }
            }
        }
    }
#endif
