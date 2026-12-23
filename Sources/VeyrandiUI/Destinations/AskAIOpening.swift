#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct AskAIAsked: Equatable {
        let run: EntityID<AnalysisRun>
        let question: String
        let card: Int?
        var landed = false
    }

    enum AskAIOpeningContent {
        case scopeOnly, noRecords, noAccounts
        case questions([NativeAskAISuggestion], enabled: Bool, awake: Bool)
    }

    struct AskAIOpening<Scope: View, Reveal: View>: View {
        let session: NativeAnalysisSession
        let content: AskAIOpeningContent
        let conversing: Bool
        let moves: Bool
        let asked: AskAIAsked?
        let language: AppLanguage
        let say: Localizer
        let actions: AskAINoticeActions
        let choose: (Int, NativeAskAISuggestion) -> Void
        let arrive: (() -> Void)?
        @ViewBuilder let scope: Scope
        @ViewBuilder let reveal: Reveal
        @Environment(ShellState.self) private var shell
        @Environment(\.dynamicTypeSize) private var textSize
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @State private var room = CGSize.zero

        private static var gap: CGFloat { 20 }
        private static var questionGap: CGFloat { 50 }
        private static var answerGap: CGFloat { 15 }

        private var blocked: NativeAnalysisFailure? {
            if case .unavailable(let reason) = session.readiness { reason } else { nil }
        }

        var body: some View {
            VStack(alignment: .leading, spacing: Self.gap) {
                header
                if let blocked {
                    AskAINotice(session: session, reason: blocked, language: language, actions: actions)
                        .padding(.horizontal, 20)
                }
                reveal.padding(.horizontal, 20)
                if asked == nil || asked?.card != nil { main.padding(.top, lead) }
                if let asked, !conversing {
                    if asked.card == nil {
                        AskAIQuestionBubble(question: asked.question)
                            .accessibilityIdentifier("native.analysis.asked")
                            .padding(.horizontal, 16).padding(.top, lead)
                            .transition(.opacity)
                    }
                    AskAIThinking(session: session, arrive: arrive) { AskAIOrbSlot() }
                        .padding(.horizontal, 16).padding(.vertical, 12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Lumen.card, in: .rect(cornerRadius: Lumen.cardRadius, style: .continuous))
                        .overlay { LumenVeilEdge() }
                        .padding(.top, Self.answerGap - Self.gap)
                        .transition(.opacity)
                }
            }
            .askAIOrb(
                AskAIOrb(
                    awake: blocked == nil, moves: moves && !reduceMotion, thinking: asked != nil,
                    running: !session.stopRequested),
                shown: session.readiness != nil
            )
            .animation(asked != nil && !reduceMotion ? Motion.settle() : nil, value: asked?.run)
            .animation(moves && !reduceMotion ? Motion.settle() : nil, value: blocked)
            .onGeometryChange(for: CGSize.self) {
                $0.size
            } action: { size in
                room = CGSize(
                    width: size.width, height: size.width == room.width ? max(size.height, room.height) : size.height)
            }
            .onChange(of: textSize) { room = .zero }
            .frame(minHeight: asked == nil && !conversing ? room.height : nil, alignment: .top)
        }

        private var lead: CGFloat { asked == nil ? 0 : Self.questionGap - Self.gap }

        private var header: some View {
            let layout =
                textSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8)) : AnyLayout(HStackLayout(spacing: 12))
            return layout {
                if !conversing, asked == nil { AskAIOrbSlot() }
                scope
            }
            .frame(minHeight: 52)
            .padding(.horizontal, 20)
        }

        @ViewBuilder private var main: some View {
            switch content {
            case .scopeOnly: EmptyView()
            case .noAccounts:
                VStack(alignment: .leading, spacing: 8) {
                    LumenWords("Choose at least one account.")
                    Button {
                        actions.recover(.changeContext)
                    } label: {
                        LumenWords("Change the data scope")
                    }
                    .buttonStyle(.actionCapsule)
                    .accessibilityIdentifier("native.analysis.noAccounts")
                }
                .padding(.horizontal, 20)
            case .noRecords:
                if asked == nil {
                    VStack(alignment: .leading, spacing: 8) {
                        LumenWords("No records yet.").accessibilityIdentifier("native.analysis.noRecords")
                        Button {
                            shell.present(.add, from: "native.analysis.addRecord")
                        } label: {
                            LumenWords("Add a record")
                        }
                        .buttonStyle(.actionCapsule)
                        .accessibilityIdentifier("native.analysis.addRecord")
                        .nativeWriteControl()
                    }
                    .padding(.horizontal, 20)
                }
            case .questions(let questions, let enabled, let awake):
                VStack(spacing: Lumen.cardGap) {
                    ForEach(Array(questions.enumerated()), id: \.offset) { index, question in
                        if asked == nil || asked?.card == index {
                            AskAIQuestionCard(
                                index: index, suggestion: question, say: say, enabled: enabled,
                                awake: awake, moves: moves, asked: asked != nil
                            ) { choose(index, question) }
                            .padding(.horizontal, asked == nil ? 0 : 16)
                            .transition(
                                .asymmetric(
                                    insertion: .opacity,
                                    removal: .opacity.animation(Motion.settle(Motion.fast))))
                        }
                    }
                }
            }
        }
    }

    struct AskAINoticeActions {
        let recover: (NativeAnalysisRecovery) -> Void
        let tryEnglish: () -> Void
    }

    private struct AskAINotice: View {
        let session: NativeAnalysisSession
        let reason: NativeAnalysisFailure
        let language: AppLanguage
        let actions: AskAINoticeActions

        private var recovery: NativeAnalysisRecovery? {
            reason == .unsupportedLanguage ? .chooseRoute : reason.recovery(attempt: 1)
        }

        var body: some View {
            VStack(alignment: .leading, spacing: 8) {
                LumenWords(String.LocalizationValue(reason.readinessKey))
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("native.analysis.readiness")
                if reason.statesRoutePromise, session.recovery == nil {
                    LumenWords("Veyrandi did not switch routes.").foregroundStyle(Lumen.secondaryInk)
                }
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 8) { ways }
                    VStack(alignment: .leading, spacing: 4) { ways }
                }
                .disabled(session.isLoading || session.isRunning)
            }
            .font(Font.allo(.body))
        }

        @ViewBuilder private var ways: some View {
            if reason == .unsupportedLanguage, language != .english {
                Button(action: actions.tryEnglish) { LumenWords("Try English") }
                    .buttonStyle(.actionCapsule)
                    .accessibilityIdentifier("native.analysis.tryEnglish")
            }
            if let recovery {
                NativeAnalysisRecoveryButton(recovery: recovery, failure: reason, action: actions.recover)
            }
        }
    }

    struct AskAIQuestionBubble: View {
        static let radius: CGFloat = 20
        let question: String

        var body: some View {
            NativeConversationQuestionText(question: question)
                .padding(.horizontal, 12).padding(.vertical, 8)
                .background(Color(.tertiarySystemFill), in: .rect(cornerRadius: Self.radius, style: .continuous))
                .frame(maxWidth: .infinity, alignment: .trailing)
        }
    }
#endif
