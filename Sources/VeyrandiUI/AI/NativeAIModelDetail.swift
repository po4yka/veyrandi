#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiPresentation

    struct NativeAIModelDetail: View {
        let session: NativeAISettingsSession
        let provider: NativeAIProvider
        let model: NativeAIModelDescriptor
        @Environment(\.dismiss) private var dismiss
        @Environment(\.locale) private var locale

        private var selected: Bool { session.preferences.models[provider] == model.id }
        private var catalog: NativeAIModelCatalog? { session.catalogs[provider] }

        var body: some View {
            LumenForm {
                capabilitySection
                NativeAIRecipientSection(provider: provider, model: model.id, retainsData: model.requiresRetention)
                useSection
            }
            .navigationTitle(Text(verbatim: model.displayName))
            .toolbarTitleDisplayMode(.inline)
            .accessibilityIdentifier("native.ai.modelDetail")
        }

        private var capabilitySection: some View {
            Section {
                if model.displayName != model.id {
                    LabeledContent {
                        Text(verbatim: model.id).foregroundStyle(Lumen.secondaryInk)
                    } label: {
                        Text.shell("Model")
                    }
                }
                LabeledContent {
                    Text.shell(provider == .chatGPTPlan ? "Checked when you send" : "Supported")
                        .foregroundStyle(Lumen.secondaryInk)
                } label: {
                    Text.shell("Structured output")
                }
                LabeledContent {
                    if let tokens = model.contextTokens {
                        Text.shell("Tokens: \(tokens.formatted(.number.locale(locale)))")
                    } else {
                        Text.shell("Not reported")
                    }
                } label: {
                    Text.shell("Context capacity")
                }
                .accessibilityIdentifier("native.ai.modelDetail.context")
                if provider != .chatGPTPlan { price }
            } footer: {
                VStack(alignment: .leading, spacing: 4) {
                    if let catalog {
                        let time = catalog.fetchedAt.formatted(
                            Date.FormatStyle(date: .abbreviated, time: .shortened).shown(in: locale))
                        Text.shell("Updated \(time)")
                    }
                    Text.shell("A listed model can still be unavailable to your account.")
                }
            }
        }

        @ViewBuilder private var price: some View {
            if let pricing = NativeAIPriceList.pricing(provider: provider, model: model.id, catalog: catalog) {
                let prompt = "\(pricing.promptUSDPerToken)", completion = "\(pricing.completionUSDPerToken)"
                Text.shell("Price per token: \(prompt) in, \(completion) out, US dollars").font(Font.allo(.footnote))
            } else {
                Text.shell("Price unknown").font(Font.allo(.footnote))
            }
        }

        private var useSection: some View {
            Section {
                if session.blocker(provider, model: model.id) == .limitUnchecked {
                    NativeAIFailureText(failure: .limitUnchecked)
                } else if selected {
                    Label {
                        Text.shell("This model is in use")
                    } icon: {
                        Image(systemName: "checkmark.circle")
                    }
                    .accessibilityIdentifier("native.ai.modelDetail.inUse")
                } else {
                    Button {
                        Task {
                            if await session.chooseModel(model.id, for: provider) { dismiss() }
                        }
                    } label: {
                        Text.shell("Use this model")
                    }
                    .buttonStyle(.actionCapsule)
                    .disabled(session.busy != nil || session.blocker(provider, model: model.id) != nil)
                    .accessibilityIdentifier("native.ai.modelDetail.use")
                }
            }
        }
    }

    struct NativeAIRecipientSection: View {
        let provider: NativeAIProvider
        var model: String?
        var retainsData: Bool?

        var body: some View {
            Section {
                LabeledContent {
                    Text(verbatim: provider.recipientName).foregroundStyle(Lumen.secondaryInk)
                } label: {
                    Text.shell("Recipient")
                }
                if let author = model.flatMap({ provider.upstreamAuthor(model: $0) }) {
                    LabeledContent {
                        Text(verbatim: author).foregroundStyle(Lumen.secondaryInk)
                    } label: {
                        Text.shell("Model provider")
                    }
                    .accessibilityIdentifier("native.ai.upstream")
                }
                LabeledContent {
                    Group {
                        if provider == .chatGPTPlan {
                            Text.shell("Your ChatGPT plan")
                        } else {
                            Text.shell(provider == .openRouter ? "Your OpenRouter account" : "Your API account")
                        }
                    }
                    .foregroundStyle(Lumen.secondaryInk)
                } label: {
                    Text.shell("Paid by")
                }
            } header: {
                Text.shell("Where it goes")
            } footer: {
                NativeAIRetentionNote(provider: provider, retainsData: retainsData)
            }
        }
    }
#endif
