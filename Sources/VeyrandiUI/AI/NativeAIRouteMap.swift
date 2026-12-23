#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiPresentation

    struct NativeAIDataRoute: Hashable, Sendable {
        enum Stop: Sendable { case nowhere, device, review, recipient }

        let route: NativeAIRoute
        let author: String?
        let reviews: Bool
        let deviceReady: Bool
        let entryCanLeave: Bool

        init(_ preferences: NativeAIPreferences, deviceReady: Bool = true) {
            route = preferences.route
            author = preferences.route.provider.flatMap { provider in
                preferences.models[provider].flatMap { provider.upstreamAuthor(model: $0) }
            }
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
        var facts: LocalizedStringKey {
            switch self {
            case .chatGPTPlan: "Recipient: OpenAI · Paid by: your ChatGPT plan"
            case .openAI: "Recipient: OpenAI · Paid by: your API account"
            case .anthropic: "Recipient: Anthropic · Paid by: your API account"
            case .openRouter: "Recipient: OpenRouter and the model provider · Paid by: your OpenRouter account"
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

    struct NativeAIRouteMap: View {
        let target: NativeAIDataRoute?
        @State private var shown: NativeAIDataRoute?
        @State private var passes = 0.0
        @Environment(\.nativePalette) private var palette
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.colorScheme) private var colorScheme
        @Environment(\.colorSchemeContrast) private var contrast
        @Environment(\.layoutDirection) private var direction
        @Environment(\.dynamicTypeSize) private var textSize
        @ScaledMetric(relativeTo: .body) private var line = LumenThreadPaint.line

        private static let widest: CGFloat = 440

        private var still: Bool { reduceMotion || ProcessInfo.processInfo.isLowPowerModeEnabled }

        private var paint: LumenThreadPaint {
            LumenThreadPaint(
                ink: OverviewColors(palette: palette).ink, tint: Lumen.tint(palette), dark: colorScheme == .dark,
                plain: contrast == .increased, line: min(line, NativeAIRouteLook.weightLimit))
        }

        var body: some View {
            VStack(alignment: .leading, spacing: 12) {
                ZStack(alignment: .top) {
                    if let shown {
                        VStack(spacing: 8) {
                            NativeAIRouteThreads(shown, paint: paint, passes: passes)
                                .scaleEffect(x: direction == .rightToLeft ? -1 : 1)
                            if !textSize.isAccessibilitySize { places(shown) }
                        }
                        .id(still ? shown : nil)
                        .transition(.opacity)
                    }
                }
                .frame(maxWidth: Self.widest, minHeight: NativeAIRouteLook.height)
                if let target { caption(target) }
            }
            .padding(.vertical, 8)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel { _ in
                if let target {
                    spoken(target.route)
                    if target.entryCanLeave { entryNote }
                }
            }
            .accessibilityHidden(target == nil)
            .accessibilityIdentifier("native.ai.map")
            .task(id: target) { if let target { play(target) } }
        }

        private var entryNote: Text { Text.shell("You can still choose a cloud provider in AI-assisted entry.") }

        private func spoken(_ route: NativeAIRoute) -> Text {
            switch route {
            case .off: Text.shell("Ask AI and cloud analysis are off.")
            case .cloud(let provider): Text.shell(provider.facts)
            case .onDevice: Text.shell("Analysis on this device sends nothing.")
            }
        }

        @ViewBuilder private func caption(_ target: NativeAIDataRoute) -> some View {
            if let provider = target.route.provider, !textSize.isAccessibilitySize {
                LabeledContent {
                    Text.shell(provider.payer)
                } label: {
                    Text.shell("Paid by")
                }
            } else {
                VStack(alignment: .leading, spacing: 4) {
                    spoken(target.route)
                    if target.entryCanLeave {
                        entryNote.font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                    }
                }
            }
        }

        private func places(_ route: NativeAIDataRoute) -> some View {
            HStack(alignment: .top, spacing: 8) {
                place(Text.shell("On this device"), .leading).foregroundStyle(Lumen.secondaryInk)
                if let provider = route.route.provider {
                    if route.relays { place(Text(verbatim: provider.name), .center) }
                    place(recipient(provider, author: route.author), .trailing)
                        .id(provider.recipientName + (route.author ?? ""))
                }
            }
            .font(Font.allo(.footnote))
        }

        private func place(_ name: Text, _ side: TextAlignment) -> some View {
            name.multilineTextAlignment(side).lineLimit(2).minimumScaleFactor(0.8)
                .frame(
                    maxWidth: .infinity, alignment: side == .leading ? .leading : side == .center ? .center : .trailing
                )
                .transition(.opacity)
        }

        private func recipient(_ provider: NativeAIProvider, author: String?) -> Text {
            guard provider == .openRouter else { return Text(verbatim: provider.recipientName) }
            return author.map { Text(verbatim: $0) } ?? Text.shell("Model provider")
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
