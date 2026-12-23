#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeAIModelPicker: View {
        let session: NativeAISettingsSession
        let provider: NativeAIProvider
        @State private var query = ""
        @Environment(\.locale) private var locale

        private var catalog: NativeAIModelCatalog? { session.catalogs[provider] }
        private var models: [NativeAIModelDescriptor] {
            let all = catalog?.models ?? []
            guard !query.isEmpty else { return all }
            return all.filter {
                $0.id.containsInSearch(query) || $0.displayName.containsInSearch(query)
            }
        }

        var body: some View {
            LumenList {
                Section {
                    ForEach(models) { model in
                        NavigationLink {
                            NativeAIModelDetail(session: session, provider: provider, model: model)
                        } label: {
                            NativeAIModelRow(model: model, selected: session.preferences.models[provider] == model.id)
                        }
                        .accessibilityIdentifier("native.ai.model.\(model.id)")
                    }
                } footer: {
                    VStack(alignment: .leading, spacing: 4) {
                        if let catalog {
                            let time = catalog.fetchedAt.formatted(
                                Date.FormatStyle(date: .abbreviated, time: .shortened).shown(in: locale))
                            Text.shell("Updated \(time)")
                            if catalog.isStale(at: session.now()) { Text.shell("This list is more than a week old.") }
                        } else {
                            Text.shell("The model list is not loaded yet.")
                        }
                        if provider != .chatGPTPlan { Text.shell("Only models with structured output are listed.") }
                        Text.shell("A listed model can still be unavailable to your account.")
                        if let failure = session.failure { NativeAIFailureText(failure: failure) }
                    }
                }
            }
            .searchable(text: $query)
            .navigationTitle(Text.shell("Model"))
            .toolbarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        Task { await session.refreshCatalog(provider) }
                    } label: {
                        Label {
                            Text.shell("Refresh the list")
                        } icon: {
                            Image(systemName: "arrow.clockwise")
                        }
                    }
                    .disabled(session.busy != nil)
                    .accessibilityIdentifier("native.ai.model.refresh")
                }
            }
            .task {
                if catalog == nil || catalog?.isStale(at: session.now()) == true {
                    await session.refreshCatalog(provider)
                }
            }
        }
    }

    struct NativeAIModelRow: View {
        let model: NativeAIModelDescriptor
        let selected: Bool

        var body: some View {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: model.displayName).foregroundStyle(Color.primary)
                    if model.displayName != model.id {
                        Text(verbatim: model.id).font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                    }
                    if model.requiresRetention {
                        Text.shell("Keeps data for 30 days").font(Font.allo(.footnote)).foregroundStyle(
                            Lumen.secondaryInk)
                    }
                    if let prompt = model.promptPriceUSD, let completion = model.completionPriceUSD {
                        Text.shell("Price per token: \(prompt) in, \(completion) out, US dollars")
                            .font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                    }
                }
                Spacer()
                if selected { Image(systemName: "checkmark").foregroundStyle(.tint).accessibilityHidden(true) }
            }
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(selected ? .isSelected : [])
        }
    }
#endif
