#if os(iOS)
    import SwiftUI
    import UIKit
    import VeyrandiApplication

    struct NativeCaptureExplainedMethod: Hashable {
        let source: NativeCaptureSource
        let state: NativeCaptureMethodState

        var title: LocalizedStringKey {
            switch source {
            case .text: "Describe a record"
            case .voice: "Voice"
            case .receipt: "Receipt or photo"
            case .document: "Read a document"
            }
        }
    }

    struct NativeCaptureMethodList: View {
        let services: NativeCaptureServices
        let disabled: Bool
        let start: (NativeCaptureSource) -> Void
        let explain: (NativeCaptureExplainedMethod) -> Void
        @Environment(\.scenePhase) private var scenePhase
        @Environment(\.locale) private var locale
        @State private var states: [NativeCaptureSource: NativeCaptureMethodState] = [:]

        var body: some View {
            Section {
                row(.text, symbol: "text.bubble")
                row(.voice, symbol: "mic")
                row(.receipt, symbol: "doc.text.viewfinder")
                row(.document, symbol: "doc")
            } header: {
                Text.shell("With AI")
            }
            .task { await readStates() }
            .onChange(of: scenePhase) { _, phase in
                if phase == .active { Task { await readStates() } }
            }
        }

        private func readStates() async {
            for source in NativeCaptureSource.allCases {
                states[source] = await services.methodState(source, locale: locale)
            }
        }

        private func row(_ source: NativeCaptureSource, symbol: String) -> some View {
            let state = states[source] ?? .available
            let method = NativeCaptureExplainedMethod(source: source, state: state)
            return Button {
                if state == .available { start(source) } else { explain(method) }
            } label: {
                Label {
                    VStack(alignment: .leading, spacing: 2) {
                        Text.shell(method.title)
                        if let note = note(state) {
                            Text.shell(note).font(.footnote).foregroundStyle(Lumen.secondaryInk)
                                .accessibilityIdentifier("native.entry.capture.\(source.rawValue).state")
                        }
                    }
                } icon: {
                    Image(systemName: symbol)
                }
            }
            .disabled(disabled)
            .accessibilityIdentifier("native.entry.capture.\(source.rawValue)")
        }

        private func note(_ state: NativeCaptureMethodState) -> LocalizedStringKey? {
            switch state {
            case .available: nil
            case .analysisOff: "Off"
            case .microphoneOff: "Microphone off"
            case .speechUnavailable: "Unavailable"
            }
        }
    }

    struct NativeCaptureMethodExplanation: View {
        let method: NativeCaptureExplainedMethod
        let openForm: () -> Void
        let openText: (() -> Void)?

        var body: some View {
            LumenForm {
                Section {
                    Label {
                        Text.shell(cause)
                    } icon: {
                        Image(systemName: "exclamationmark.circle")
                    }
                    .accessibilityIdentifier("native.capture.method.cause")
                    if method.state == .microphoneOff {
                        Button {
                            if let url = URL(string: UIApplication.openSettingsURLString) {
                                UIApplication.shared.open(url)
                            }
                        } label: {
                            Text.shell("Open Settings")
                        }
                        .accessibilityIdentifier("native.capture.method.settings")
                    }
                }
                Section {
                    Button(action: openForm) { Text.shell("Open the form") }
                        .accessibilityIdentifier("native.capture.method.form")
                    if let openText, method.state != .analysisOff {
                        Button(action: openText) { Text.shell("Text card") }
                            .accessibilityIdentifier("native.capture.method.text")
                    }
                } header: {
                    Text.shell("Other ways to add")
                }
            }
            .navigationTitle(Text.shell(method.title))
            .toolbarTitleDisplayMode(.inline)
        }

        private var cause: LocalizedStringKey {
            switch method.state {
            case .analysisOff: "AI analysis is off. Choose a route in Settings > AI analysis."
            case .microphoneOff:
                "Microphone access is off for Veyrandi. Turn it on in iPhone Settings, or type your text."
            case .speechUnavailable:
                "Speech recognition is not available for this language on this iPhone. Type your text instead."
            case .available: ""
            }
        }
    }
#endif
