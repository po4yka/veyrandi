#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    enum AskAIPath: Equatable {
        case device
        case cloud(NativeAIProvider, model: String)

        init?(_ readiness: NativeAnalysisReadiness?) {
            switch readiness {
            case .available(let info): self = info.provider.map { .cloud($0, model: info.modelID) } ?? .device
            case .unavailable(let reason) where reason.isDeviceState: self = .device
            case .unavailable, nil: return nil
            }
        }

        var symbol: String { (self == .device ? NativeDataPath.device : .cloud).symbol }

        @MainActor var recipient: Text {
            switch self {
            case .device: Text.shell("This device only")
            case .cloud(.chatGPTPlan, _):
                Text.shell("Veyrandi sends the selected data to OpenAI using your ChatGPT plan.")
            case .cloud(let provider, _):
                Text.shell(
                    "Your question and the data scope go to \(provider.name). You pay with your own account.")
            }
        }

        @MainActor var model: Text {
            switch self {
            case .device: Text.shell("Apple on-device model")
            case .cloud(let provider, let model): Text(verbatim: provider.name + " · " + model)
            }
        }
    }

    struct AskAIPathLine: View {
        let path: AskAIPath?
        let language: AppLanguage
        let brief: Bool
        let open: () -> Void
        @Environment(\.locale) private var locale

        var body: some View {
            Button(action: open) {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    if let path { Image(systemName: path.symbol).accessibilityHidden(true) }
                    text.fixedSize(horizontal: false, vertical: true).multilineTextAlignment(.leading)
                    Spacer(minLength: 0)
                    Image(systemName: "slider.horizontal.3").foregroundStyle(.tint)
                        .accessibilityLabel(Text.shell("Details"))
                }
                .font(Font.allo(.footnote)).foregroundStyle(Color.primary)
                .frame(minHeight: 44)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier(identifier)
        }

        private var identifier: String {
            switch path {
            case .device: "native.analysis.deviceOnly"
            case .cloud: "native.analysis.cloudRoute"
            case nil: "native.analysis.details"
            }
        }

        private var text: Text {
            switch path {
            case .device:
                Text(verbatim: Localizer(locale: locale)("This device only") + " · " + language.nativeName)
            case .cloud(let provider, let model) where brief:
                AskAIPath.cloud(provider, model: model).model
            case .cloud(let provider, let model): AskAIPath.cloud(provider, model: model).recipient
            case nil: Text(verbatim: language.nativeName)
            }
        }
    }

    struct AskAIRouteSheet: View {
        let session: NativeAnalysisSession
        @Binding var language: AppLanguage
        let reload: () -> Void
        @Environment(\.dismiss) private var dismiss
        @Environment(\.dynamicTypeSize) private var textSize

        var body: some View {
            NavigationStack {
                LumenForm {
                    route
                    Section {
                        Text.shell("Answers change no records. A proposed change applies only after you review it.")
                            .accessibilityIdentifier("native.analysis.authorityCaption")
                    }
                }
                .lumenSheetTitle("Details")
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button {
                            dismiss()
                        } label: {
                            Text.shell("Done")
                        }
                        .accessibilityIdentifier("native.analysis.route.done")
                    }
                }
            }
            .environment(\.settingsSheetDismiss, dismiss)
            .presentationDetents(textSize.isAccessibilitySize ? [.large] : [.medium, .large])
        }

        private var route: some View {
            let path = AskAIPath(session.readiness)
            return Section {
                NavigationLink {
                    NativeSettingsPage(kind: .aiAnalysis).onDisappear(perform: reload)
                } label: {
                    path?.model ?? Text.shell("Choose a route")
                }
                .accessibilityIdentifier("native.analysis.route")
                languagePicker
                state
            } footer: {
                if path == .device {
                    Text.shell("Analysis on this device sends nothing.")
                } else if let path {
                    VStack(alignment: .leading, spacing: 4) {
                        path.recipient
                        if case .cloud(.openRouter, _) = path { Text.shell(NativeAIRetention.forwarding) }
                    }
                }
            }
            .disabled(session.isLoading || session.isRunning)
        }

        private var languagePicker: some View {
            LumenPicker(selection: $language) {
                ForEach(AppLanguage.available(in: Bundle.veyrandiUI.localizations), id: \.self) {
                    Text(verbatim: $0.nativeName).tag($0)
                }
            } label: {
                Text.shell("Analysis language")
            }
            .accessibilityIdentifier("native.analysis.language")
        }

        @ViewBuilder private var state: some View {
            switch session.readiness {
            case .available(let info) where info.provider == nil:
                Text.shell("The on-device model is ready.").foregroundStyle(Color.primary)
                    .accessibilityIdentifier("native.analysis.modelRuntime")
            case .unavailable(let reason):
                Text.shell(LocalizedStringKey(reason.readinessKey))
                    .accessibilityIdentifier("native.analysis.route.readiness")
            case .available, nil: EmptyView()
            }
        }
    }
#endif
