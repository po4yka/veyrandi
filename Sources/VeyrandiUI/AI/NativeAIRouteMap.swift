#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiPresentation

    struct NativeAIDataRoute: Hashable, Sendable {
        enum Stop: Sendable { case nowhere, device, review, recipient }

        let route: NativeAIRoute
        let reviews: Bool
        let deviceReady: Bool
        let entryCanLeave: Bool

        init(_ preferences: NativeAIPreferences, deviceReady: Bool = true) {
            route = preferences.route
            reviews = preferences.reviewsBeforeSending
            self.deviceReady = deviceReady
            entryCanLeave =
                preferences.route == .onDevice
                && NativeAIProvider.allCases.contains {
                    $0 != .chatGPTPlan && preferences.models[$0] != nil && preferences.credentials[$0] != nil
                }
        }

        var leaves: Bool { route.provider != nil }
        var relays: Bool { route.provider == .openRouter }
        var answers: Bool { leaves || (route == .onDevice && deviceReady) }

        var stop: Stop {
            guard answers else { return .nowhere }
            guard leaves else { return .device }
            return reviews ? .review : .recipient
        }

        func sendsAgain(after earlier: Self) -> Bool {
            stop != .nowhere && (route != earlier.route || stop != earlier.stop)
        }
    }

    extension NativeAIProvider {
        @MainActor var nextStop: Text? {
            switch self {
            case .chatGPTPlan: Text(verbatim: recipientName)
            case .openRouter: Text.shell("Model provider")
            case .openAI, .anthropic: nil
            }
        }

        var payer: LocalizedStringKey {
            switch self {
            case .chatGPTPlan: "Your ChatGPT plan"
            case .openAI, .anthropic: "Your API account"
            case .openRouter: "Your OpenRouter account"
            }
        }
    }

    struct NativeAINextStop: View {
        let name: Text

        var body: some View {
            HStack(spacing: 4) {
                Image(systemName: "arrow.turn.down.right").flipsForRightToLeftLayoutDirection(true)
                name
            }
            .font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
        }
    }

    struct NativeAIRouteFacts: View {
        let provider: NativeAIProvider

        var body: some View {
            Text.shell("Data recipient")
            Text(verbatim: provider.recipientName)
            if provider == .openRouter { Text.shell("Model provider") }
            Text.shell("Paid by")
            Text.shell(provider.payer)
        }
    }

    struct NativeAIRouteMap: View {
        let target: NativeAIDataRoute
        var failure: NativeAnalysisFailure?
        let ready: Bool
        @State private var shown: NativeAIDataRoute?
        @State private var passes = 0.0
        @Environment(\.nativePalette) private var palette
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.colorScheme) private var colorScheme
        @Environment(\.colorSchemeContrast) private var contrast
        @Environment(\.layoutDirection) private var direction
        @Environment(\.dynamicTypeSize) private var textSize
        @ScaledMetric(relativeTo: .body) private var line = LumenThreadPaint.line

        private var still: Bool { reduceMotion || ProcessInfo.processInfo.isLowPowerModeEnabled }

        private var paint: LumenThreadPaint {
            LumenThreadPaint(
                ink: OverviewColors(palette: palette).ink, tint: Lumen.tint(palette), dark: colorScheme == .dark,
                plain: contrast == .increased, line: min(line, NativeAIRouteLook.weightLimit))
        }

        var body: some View {
            let route = shown ?? target
            VStack(alignment: .leading, spacing: 12) {
                ZStack(alignment: .top) {
                    VStack(spacing: 8) {
                        NativeAIRouteThreads(route, paint: paint, passes: passes)
                            .scaleEffect(x: direction == .rightToLeft ? -1 : 1)
                        if !textSize.isAccessibilitySize { places(route) }
                    }
                    .id(still ? route : nil)
                    .transition(.opacity)
                }
                caption(target)
            }
            .padding(.vertical, 8)
            .opacity(ready ? 1 : 0)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel { _ in
                if let provider = target.route.provider {
                    NativeAIRouteFacts(provider: provider)
                } else {
                    local(target)
                }
            }
            .accessibilityHidden(!ready)
            .accessibilityIdentifier("native.ai.map")
            .task(id: ready ? target : nil) { if ready { play(target) } }
        }

        private var entryNote: Text { Text.shell("You can still choose a cloud provider in AI-assisted entry.") }

        @ViewBuilder private func local(_ target: NativeAIDataRoute) -> some View {
            Text.shell(
                target.route == .off ? "Ask AI and cloud analysis are off." : "Analysis on this device sends nothing.")
            Group {
                if let failure { Text.shell(LocalizedStringKey(failure.readinessKey)) }
                if target.entryCanLeave { entryNote }
            }
            .font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
        }

        @ViewBuilder private func caption(_ target: NativeAIDataRoute) -> some View {
            if let provider = target.route.provider {
                if textSize.isAccessibilitySize {
                    LabeledContent {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(verbatim: provider.recipientName)
                            if provider == .openRouter, let next = provider.nextStop { NativeAINextStop(name: next) }
                        }
                    } label: {
                        Text.shell("Data recipient")
                    }
                }
                LabeledContent {
                    Text.shell(provider.payer)
                } label: {
                    Text.shell("Paid by")
                }
            } else {
                VStack(alignment: .leading, spacing: 4) { local(target) }
            }
        }

        private func places(_ route: NativeAIDataRoute) -> some View {
            HStack(alignment: .top, spacing: 8) {
                place(Text.shell("On this device"), .leading).foregroundStyle(Lumen.secondaryInk)
                if let provider = route.route.provider {
                    if route.relays { place(Text(verbatim: provider.name), .center) }
                    place(
                        route.relays ? Text.shell("Model provider") : Text(verbatim: provider.recipientName), .trailing
                    )
                    .id(provider)
                }
            }
            .font(Font.allo(.footnote))
        }

        private func place(_ name: Text, _ side: TextAlignment) -> some View {
            name.multilineTextAlignment(side).lineLimit(2).minimumScaleFactor(0.8)
                .fixedSize(horizontal: false, vertical: true)
                .frame(
                    maxWidth: .infinity, alignment: side == .leading ? .leading : side == .center ? .center : .trailing
                )
                .transition(.opacity)
        }

        private func play(_ next: NativeAIDataRoute) {
            guard shown != next else { return }
            guard let shown, !still else {
                withAnimation(shown == nil ? nil : Motion.settle(Motion.reduced)) { self.shown = next }
                return
            }
            withAnimation(Motion.settle(Motion.long)) { self.shown = next }
            if next.sendsAgain(after: shown) { withAnimation(Motion.lumen) { passes += 1 } }
        }
    }
#endif
