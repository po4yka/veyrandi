#if os(iOS)
    import SwiftUI
    import UIKit
    import VeyrandiApplication

    /// An AI entry method that cannot open, and why.
    struct NativeCaptureExplainedMethod: Hashable {
        let source: NativeCaptureSource
        let state: NativeCaptureMethodState

        var title: LocalizedStringKey {
            switch source {
            case .text: "Text card"
            case .voice: "Voice"
            case .receipt: "Receipt or photo"
            case .document: "File import"
            }
        }
    }

    /// The AI entry methods of the Add chooser with their one availability state. An unavailable method still opens,
    /// to explain why. The state is read again when the person returns from Settings.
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
            // The sheet can report an inactive scene when it appears, so the first read does not wait for it.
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
                            Text.shell(note).font(.footnote).foregroundStyle(.secondary)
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

    /// Why an AI entry method cannot open: the cause, the fix, and the other ways to add. The form is always here.
    struct NativeCaptureMethodExplanation: View {
        let method: NativeCaptureExplainedMethod
        let openForm: () -> Void
        /// Opens the Text card, when the cause leaves it available.
        let openText: (() -> Void)?

        var body: some View {
            Form {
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
