#if os(iOS)
    import SwiftUI
    import UIKit
    import VeyrandiApplication
    import VeyrandiPresentation

    struct NativeCaptureExplainedMethod: Hashable {
        let source: NativeCaptureSource
        let state: NativeCaptureMethodState

        var sourceName: LocalizedStringKey {
            switch source {
            case .text: "Text"
            case .document: "File"
            case .receipt, .voice: title
            }
        }

        var title: LocalizedStringKey {
            switch source {
            case .text: "Text card"
            case .voice: "Voice"
            case .receipt: "Receipt or photo"
            case .document: "File import"
            }
        }
    }

    struct NativeEntryMethodPair<Content: View>: View {
        @Environment(\.dynamicTypeSize) private var textSize
        @Environment(\.verticalSizeClass) private var height
        var joined = false
        @ViewBuilder var content: Content

        var body: some View {
            let layout =
                textSize >= .xxLarge && (height != .compact || joined)
                ? AnyLayout(VStackLayout(spacing: joined ? 0 : 8))
                : AnyLayout(HStackLayout(spacing: joined ? 0 : 12))
            layout { content }.fixedSize(horizontal: false, vertical: true)
        }
    }

    struct NativeCaptureMethodList: View {
        let services: NativeCaptureServices
        let disabled: Bool
        let start: (NativeCaptureSource) -> Void
        let explain: (NativeCaptureExplainedMethod) -> Void
        @Environment(\.scenePhase) private var scenePhase
        @Environment(\.colorScheme) private var scheme
        @Environment(\.nativePalette) private var palette
        @Environment(\.locale) private var locale
        @State private var states: [NativeCaptureSource: NativeCaptureMethodState] = [:]

        var body: some View {
            Section {
                VStack(spacing: 0) {
                    pair(.receipt, .voice)
                    Divider()
                    pair(.text, .document)
                }
                .listRowInsets(EdgeInsets())
            } header: {
                Text.shell("Autofill").textCase(nil)
                    .foregroundStyle(scheme == .dark ? Color.primary : Lumen.secondaryInk)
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

        private func pair(_ first: NativeCaptureSource, _ second: NativeCaptureSource) -> some View {
            NativeEntryMethodPair(joined: true) {
                row(first)
                Divider()
                row(second)
            }
        }

        private func row(_ source: NativeCaptureSource) -> some View {
            let state = states[source] ?? .available
            let method = NativeCaptureExplainedMethod(source: source, state: state)
            return Button {
                if state == .available { start(source) } else { explain(method) }
            } label: {
                VStack(spacing: 4) {
                    Text.shell(method.sourceName)
                    if let note = note(state) {
                        Text.shell(note).font(Font.allo(.footnote))
                            .foregroundStyle(scheme == .dark ? Color.primary : Lumen.secondaryInk)
                            .accessibilityIdentifier("native.entry.capture.\(source.rawValue).state")
                    }
                }
                .multilineTextAlignment(.center)
                .padding(.horizontal, 12).padding(.vertical, 12)
                .frame(maxWidth: .infinity, minHeight: 52, maxHeight: .infinity)
                .contentShape(.rect)
            }
            .buttonStyle(.borderless)
            .tint(ShellTint.color(for: palette))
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
                        .buttonStyle(.actionCapsule)
                        .accessibilityIdentifier("native.capture.method.settings")
                    }
                }
                Section {
                    Button(action: openForm) { Text.shell("Open the form") }
                        .buttonStyle(.actionCapsule)
                        .accessibilityIdentifier("native.capture.method.form")
                    if let openText, method.state != .analysisOff {
                        Button(action: openText) { Text.shell("Text card") }
                            .buttonStyle(.actionCapsule)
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
                "Microphone access is off for Veyrandi. Turn it on in Settings, or type your text."
            case .speechUnavailable:
                "Speech recognition is not available for this language on this device. Type your text instead."
            case .available: ""
            }
        }
    }
#endif
