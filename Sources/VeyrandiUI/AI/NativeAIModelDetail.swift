#if os(iOS)
    import SwiftUI
    import VeyrandiApplication

    /// One model of the list: what it can do, where a request goes, and Use this model. A listed model can still be
    /// unavailable to the account, so the page does not claim permission.
    struct NativeAIModelDetail: View {
        let session: NativeAISettingsSession
        let provider: NativeAIProvider
        let model: NativeAIModelDescriptor
        @Environment(\.dismiss) private var dismiss

        private var selected: Bool { session.preferences.models[provider] == model.id }
        private var catalog: NativeAIModelCatalog? { session.catalogs[provider] }

        var body: some View {
            Form {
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
                        Text(verbatim: model.id)
                    } label: {
                        Text.shell("Model")
                    }
                }
                LabeledContent {
                    Text.shell("Supported")
                } label: {
                    Text.shell("Structured output")
                }
                LabeledContent {
                    if let tokens = model.contextTokens {
                        Text.shell("Tokens: \(tokens.formatted())")
                    } else {
                        Text.shell("Not reported")
                    }
                } label: {
                    Text.shell("Context capacity")
                }
                .accessibilityIdentifier("native.ai.modelDetail.context")
                price
            } footer: {
                VStack(alignment: .leading, spacing: 4) {
                    if let catalog {
                        Text.shell("Updated \(catalog.fetchedAt.formatted(date: .abbreviated, time: .shortened))")
                    }
                    Text.shell("A listed model can still be unavailable to your account.")
                }
            }
        }

        @ViewBuilder private var price: some View {
            if let pricing = NativeAIPriceList.pricing(provider: provider, model: model.id, catalog: catalog) {
                let prompt = "\(pricing.promptUSDPerToken)", completion = "\(pricing.completionUSDPerToken)"
                Text.shell("Price per token: \(prompt) in, \(completion) out, US dollars").font(.footnote)
            } else {
                Text.shell("Price unknown").font(.footnote)
            }
        }

        private var useSection: some View {
            Section {
                if selected {
                    Label {
                        Text.shell("This model is in use")
                    } icon: {
                        Image(systemName: "checkmark.circle")
                    }
                    .accessibilityIdentifier("native.ai.modelDetail.inUse")
                } else {
                    Button {
                        Task {
                            await session.chooseModel(model.id, for: provider)
                            dismiss()
                        }
                    } label: {
                        Text.shell("Use this model")
                    }
                    .disabled(session.busy != nil)
                    .accessibilityIdentifier("native.ai.modelDetail.use")
                }
            }
        }
    }

    /// Who receives a request of this route, who pays, and what the provider keeps.
    struct NativeAIRecipientSection: View {
        let provider: NativeAIProvider
        var model: String?
        var retainsData: Bool?

        var body: some View {
            Section {
                LabeledContent {
                    Text(verbatim: provider.name)
                } label: {
                    Text.shell("Recipient")
                }
                if let author = model.flatMap({ provider.upstreamAuthor(model: $0) }) {
                    LabeledContent {
                        Text(verbatim: author)
                    } label: {
                        Text.shell("Model provider")
                    }
                    .accessibilityIdentifier("native.ai.upstream")
                }
                LabeledContent {
                    Text.shell(provider == .openRouter ? "Your OpenRouter account" : "Your API account")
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
