#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// The Text card: up to 600 characters, an example, the data path, and Analyze.
    struct NativeCaptureTextInput: View {
        @Bindable var session: NativeCaptureSession
        let today: FinancialDate
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @FocusState private var focused: Bool

        var body: some View {
            Form {
                Section {
                    TextField(
                        text: limited($session.text), prompt: Text.shell("Coffee 4.50, lunch 12 yesterday"),
                        axis: .vertical
                    ) {
                        Text.shell("What did you pay or receive?")
                    }
                    .lineLimit(5...12)
                    .focused($focused)
                    .nativeCaptureMasked(hidden && !focused, text: session.text)
                    .accessibilityIdentifier("native.capture.text")
                    if session.text.isEmpty {
                        Button {
                            session.text = Localizer(locale: locale)("Coffee 4.50, lunch 12.00")
                        } label: {
                            Text.shell("Try an example")
                        }
                        .buttonStyle(.actionCapsule)
                        .accessibilityIdentifier("native.capture.example")
                    }
                } footer: {
                    VStack(alignment: .leading, spacing: 4) {
                        Text.shell("\(session.text.count) of 600 characters").monospacedDigit()
                        NativeCapturePathCaption(session: session)
                        NativeCaptureFailureText(failure: session.failure)
                    }
                }
                NativeCaptureRoutePicker(session: session)
                NativeCaptureProgress(session: session)
            }
            .safeAreaInset(edge: .bottom) {
                NativeCaptureDock(
                    enabled: !session.busy && !session.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
                    identifier: "native.capture.analyze"
                ) {
                    focused = false
                    session.analyze(today: today, locale: locale)
                } label: {
                    Text.shell("Analyze")
                }
            }
            .onAppear { if session.text.isEmpty { focused = true } }
        }

        private func limited(_ binding: Binding<String>) -> Binding<String> {
            .init(
                get: { binding.wrappedValue },
                set: { binding.wrappedValue = String($0.prefix(NativeCaptureInput.textLimit)) })
        }
    }
#endif
