#if os(iOS)
    import SafariServices
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiPresentation

    struct ChatGPTPlanPage: View {
        let session: NativeAISettingsSession
        @State private var browser: Browser?
        @State private var authorization: Task<Void, Never>?
        @State private var opened = false

        private struct Browser: Identifiable {
            let id = UUID()
            let url: URL
        }

        var body: some View {
            LumenForm {
                accountSection
                if session.planAccount?.permitsUsage == true {
                    Section {
                        NavigationLink {
                            NativeAIModelPicker(session: session, provider: .chatGPTPlan)
                        } label: {
                            LabeledContent {
                                Text(verbatim: session.preferences.models[.chatGPTPlan] ?? "")
                                    .foregroundStyle(Lumen.secondaryInk)
                            } label: {
                                Text.shell("Model")
                            }
                        }
                        if session.preferences.route == .cloud(.chatGPTPlan) {
                            Text.shell("In use for AI analysis")
                        } else {
                            Button {
                                Task { await session.use(.cloud(.chatGPTPlan)) }
                            } label: {
                                Text.shell("Use ChatGPT for Ask AI")
                            }
                            .buttonStyle(.actionCapsule)
                            .disabled(session.blocker(.chatGPTPlan) != nil)
                        }
                    }
                }
                usageSection
            }
            .disabled(session.busy != nil)
            .navigationTitle(Text.shell("ChatGPT plan"))
            .task {
                await session.openPlanSettings()
                opened = true
            }
            .sheet(
                item: $browser, onDismiss: { authorization?.cancel() },
                content: { item in
                    ChatGPTPlanBrowser(url: item.url).ignoresSafeArea()
                }
            )
            .onDisappear { if browser == nil { authorization?.cancel() } }
        }

        private var usageSection: some View {
            Section {
                if let usageURL = URL(string: "https://chatgpt.com/settings/usage") {
                    Link(destination: usageURL) {
                        Text.shell("Manage usage in ChatGPT")
                    }
                    .buttonStyle(.actionCapsule)
                }
                if session.remoteRevocationUnconfirmed {
                    Text.shell("Disconnected on this device. Check access in ChatGPT settings.")
                }
                if let failure = session.failure {
                    if [.keyRejected, .signInFailed, .permissionDenied].contains(failure) {
                        Text.shell("ChatGPT did not authorize this connection. Connect again.")
                    } else {
                        NativeAIFailureText(failure: failure)
                    }
                }
            }
        }

        private var accountSection: some View {
            Section {
                if let account = session.planAccount {
                    LabeledContent {
                        Text(verbatim: account.label).foregroundStyle(Lumen.secondaryInk).privacySensitive()
                    } label: {
                        Text.shell("ChatGPT account")
                    }
                    if !account.permitsUsage {
                        Text.shell("Allow access to your ChatGPT plan to send a question.")
                    }
                }
                if session.planAccount == nil, !opened {
                    LumenWaitRows(count: 2)
                } else if session.planAccount?.permitsUsage != true {
                    LumenWorkButton {
                        await connect(switchAccount: false)
                    } label: {
                        Text.shell("Continue with ChatGPT")
                    }
                    .buttonStyle(.actionCapsule)
                }
                if session.planAccount != nil {
                    LumenWorkButton {
                        await connect(switchAccount: true)
                    } label: {
                        Text.shell("Switch ChatGPT account")
                    }
                    .buttonStyle(.actionCapsule)
                    LumenWorkButton(role: .destructive) {
                        await session.disconnectPlan()
                    } label: {
                        Text.shell("Disconnect ChatGPT")
                    }
                    .buttonStyle(.actionCapsule)
                }
            } footer: {
                Text.shell("Ask AI uses your ChatGPT plan or the credits you allow in ChatGPT.")
            }
        }

        private func connect(switchAccount: Bool) async {
            let task = Task {
                await session.connectPlan(switchAccount: switchAccount) { url in
                    if !Task.isCancelled { browser = Browser(url: url) }
                }
                authorization = nil
                browser = nil
            }
            authorization = task
            await task.value
        }
    }

    private struct ChatGPTPlanBrowser: UIViewControllerRepresentable {
        let url: URL
        @Environment(\.dismiss) private var dismiss

        final class Coordinator: NSObject, SFSafariViewControllerDelegate {
            var close: () -> Void
            init(close: @escaping () -> Void) { self.close = close }
            func safariViewControllerDidFinish(_ controller: SFSafariViewController) { close() }
        }

        func makeCoordinator() -> Coordinator { Coordinator { dismiss() } }
        func makeUIViewController(context: Context) -> SFSafariViewController {
            let browser = SFSafariViewController(url: url)
            browser.delegate = context.coordinator
            return browser
        }
        func updateUIViewController(_ controller: SFSafariViewController, context: Context) {}
    }
#endif
