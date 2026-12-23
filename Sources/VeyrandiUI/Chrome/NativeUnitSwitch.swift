#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeUnitSwitch: View {
        @Environment(ShellState.self) private var shell: ShellState?
        @Environment(\.nativeLifeTime) private var lifeTime
        @Environment(\.nativeCurrencySession) private var currency
        @Environment(\.nativePurchases) private var purchases
        @Environment(\.nativeLongevity) private var longevity
        @Environment(\.animatesUnitRing) private var animatesRing
        @Environment(\.colorSchemeContrast) private var contrast
        @State private var selectingBasis = false
        @State private var savedBasis = false
        @State private var offeringProfile = false
        @State private var center = CGPoint.zero
        @Namespace private var thumb

        var body: some View {
            if let shell {
                let life = shell.lifeTimeUnit && lifeTime != nil
                HStack(spacing: 0) {
                    unitButton(life: false, selected: !life, shell: shell)
                    unitButton(life: true, selected: life, shell: shell)
                }
                .buttonStyle(.plain)
                .padding(4)
                .lumenFloating(.line)
                .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                .accessibilityElement(children: .contain)
                .accessibilityLabel(Text.shell("Display unit"))
                .onGeometryChange(for: CGPoint.self) {
                    let frame = $0.frame(in: .global)
                    return CGPoint(x: frame.midX, y: frame.midY)
                } action: {
                    center = $0
                }
                .sheet(isPresented: $selectingBasis, onDismiss: offerProfileAfterBasis) { basisSheet(shell) }
                .sheet(isPresented: $offeringProfile, onDismiss: answerProfileOffer) {
                    if let longevity { NativeLongevityOffer(session: longevity) { offeringProfile = false } }
                }
            }
        }

        private func unitButton(life: Bool, selected: Bool, shell: ShellState) -> some View {
            let name = life ? "hourglass" : moneyGlyph
            let label = life ? Text.shell("Time") : Text.shell("Money")
            return Button {
                select(life, shell)
            } label: {
                segment(name, selected: selected)
            }
            .accessibilityLabel(label)
            .accessibilityAddTraits(selected ? .isSelected : [])
            .accessibilityIdentifier(life ? "shell.unitSwitch.time" : "shell.unitSwitch.money")
            .accessibilityShowsLargeContentViewer {
                Label {
                    label
                } icon: {
                    Image(systemName: name)
                }
            }
        }

        @ViewBuilder private func basisSheet(_ shell: ShellState) -> some View {
            if let purchases {
                NavigationStack {
                    NativeEarningBasisPage(session: purchases) {
                        savedBasis = true
                        selectingBasis = false
                        apply(true, shell)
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
            Image(systemName: name).font(Font.allo(.subheadline, weight: .medium))
                .foregroundStyle(selected ? Color.primary : Lumen.secondaryInk)
                .frame(width: 44, height: 44)
                .background {
                    if selected {
                        let fill = Capsule().fill(Color.primary.opacity(contrast == .increased ? 0.24 : 0.12))
                            .overlay {
                                if contrast == .increased { Capsule().strokeBorder(Color.primary, lineWidth: 1.5) }
                            }
                        if animatesRing {
                            fill.matchedGeometryEffect(id: "thumb", in: thumb)
                        } else {
                            fill
                        }
                    }
                }
                .contentShape(.rect)
        }

        private func select(_ life: Bool, _ shell: ShellState) {
            guard !life || lifeTime != nil else {
                savedBasis = false
                selectingBasis = purchases != nil
                return
            }
            let turnsOn = life && !shell.lifeTimeUnit
            apply(life, shell)
            if turnsOn { offerProfile() }
        }

        private func offerProfile() {
            offeringProfile = longevity?.model.offersProfile == true
        }

        private func offerProfileAfterBasis() {
            guard savedBasis else { return }
            savedBasis = false
            offerProfile()
        }

        private func answerProfileOffer() {
            guard let longevity, longevity.model.offersProfile else { return }
            Task { await longevity.answerOffer() }
        }

        private func apply(_ life: Bool, _ shell: ShellState) {
            guard shell.lifeTimeUnit != life else { return }
            shell.startUnitRing(at: center, animated: animatesRing, now: Date())
            withAnimation(animatesRing ? Motion.select : Motion.fade) { shell.lifeTimeUnit = life }
        }
    }

    struct NativeUnitRing: View {
        let state: ShellState
        @Environment(\.animatesUnitRing) private var animatesRing

        var body: some View {
            let started = animatesRing ? state.unitRingStarted : nil
            GeometryReader { proxy in
                if let started, let origin = state.unitRingOrigin {
                    let frame = proxy.frame(in: .global)
                    TimelineView(.animation) { tick in
                        let fraction = tick.date.timeIntervalSince(started) / Motion.seconds(Motion.lumenDuration)
                        let progress = Motion.unitCurve.value(at: min(max(fraction, 0), 1))
                        LumenUnitRingBand(
                            progress: state.lifeTimeUnit ? progress : 1 - progress,
                            center: CGPoint(x: origin.x - frame.minX, y: origin.y - frame.minY),
                            reach: LumenUnitRingBand.reach(from: origin, in: frame))
                    }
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
            .nativeChangeHaptic(.impact(weight: .medium), on: state.lifeTimeUnit)
            .onChange(of: animatesRing) { _, enabled in
                if !enabled { state.endUnitRing() }
            }
            .task(id: started) {
                guard let started else { return }
                let remaining = Motion.seconds(Motion.lumenDuration) - Date().timeIntervalSince(started)
                do {
                    if remaining > 0 { try await Task.sleep(for: .seconds(remaining)) }
                } catch {
                    return
                }
                if !Task.isCancelled { state.endUnitRing(started: started) }
            }
        }
    }
#endif
