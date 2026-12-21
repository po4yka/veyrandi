#if os(iOS)
    import Accessibility
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeOverviewCustomization: View {
        @Environment(\.nativeOverviewContentSession) private var content
        @Environment(\.dismiss) private var dismiss
        @Environment(\.locale) private var locale
        @Environment(\.nativeLongevity) private var longevity
        @State private var draft: [DashboardBlock] = []
        @State private var initialized = false
        @State private var revision: Revision?

        var body: some View {
            NavigationStack {
                LumenList {
                    editableSections
                    if content?.failed == true {
                        VStack(alignment: .leading) {
                            Text.shell("Overview changes could not be saved. Your edits are kept. Try Done again.")
                            Button {
                                Task {
                                    await content?.load()
                                    revision = content?.value?.revision
                                }
                            } label: {
                                Text.shell("Use current version for these inputs")
                            }
                        }
                    }
                }
                .environment(\.editMode, .constant(.active))
                .accessibilityIdentifier("native.overview.customization")
                .navigationTitle(Text.shell("Customize Overview"))
                .toolbarTitleDisplayMode(.inline)
                .toolbar { actions }
                .task(id: content?.value?.revision) {
                    guard !initialized else { return }
                    await content?.load()
                    if let value = content?.value {
                        draft = value.blocks; revision = value.revision; initialized = true
                    }
                }
            }
            .interactiveDismissDisabled(content?.isSaving == true)
        }

        private var dayCountAvailable: Bool { longevity?.model.count != nil }

        private var listed: [DashboardBlock] {
            NativeLongevityOverview.shown(draft, available: dayCountAvailable)
        }

        private var editableSections: some View {
            Group {
                Section {
                    ForEach(listed.filter { !$0.hidden }, id: \.kind) { block in row(block) }
                        .onMove(perform: move)
                        .moveDisabled(!initialized || content?.isSaving == true)
                } header: {
                    Text.shell("On the dashboard")
                }
                let hidden = listed.filter(\.hidden)
                if !hidden.isEmpty {
                    Section {
                        ForEach(hidden, id: \.kind) { block in row(block) }
                    } header: {
                        Text.shell("Hidden")
                    }
                }
                additions
            }
            .disabled(!initialized || content?.isSaving == true)
        }

        @ViewBuilder private var additions: some View {
            let available = NativeLongevityOverview.addable(DashboardBlockKind.allCases, available: dayCountAvailable)
                .filter { kind in !draft.contains { $0.kind == kind } }
            if !available.isEmpty {
                Section {
                    ForEach(available, id: \.self) { kind in
                        Button {
                            draft.append(.init(kind: kind))
                        } label: {
                            Label {
                                Text.shell(LocalizedStringKey(kind.overviewKey))
                            } icon: {
                                Image(systemName: "plus.circle")
                            }
                        }
                        .accessibilityIdentifier("native.overview.add." + kind.overviewID)
                    }
                } header: {
                    Text.shell("Add blocks")
                }
            }
        }

        @ToolbarContentBuilder private var actions: some ToolbarContent {
            ToolbarItem(placement: .cancellationAction) {
                Button {
                    dismiss()
                } label: {
                    Text.shell("Cancel")
                }
                .disabled(content?.isSaving == true)
                .accessibilityIdentifier("native.overview.customize.cancel")
            }
            ToolbarItem(placement: .confirmationAction) {
                Button {
                    Task {
                        guard let content, let revision, let mode = content.value?.cashFlowMode else { return }
                        if await content.saveLayout(blocks: draft, mode: mode, expectedRevision: revision) {
                            dismiss()
                        }
                    }
                } label: {
                    Text.shell("Done")
                }
                .disabled(!initialized || content?.value == nil || content?.isSaving == true)
                .accessibilityIdentifier("native.overview.customize.done")
            }
        }

    }

    extension NativeOverviewCustomization {
        private func row(_ block: DashboardBlock) -> some View {
            let peers = listed.filter { $0.hidden == block.hidden }
            let canMoveUp = peers.first?.kind != block.kind
            let canMoveDown = peers.last?.kind != block.kind
            let name = Text.shell(LocalizedStringKey(block.kind.overviewKey))
            return HStack {
                moveMenu(block, name: name, canMoveUp: canMoveUp, canMoveDown: canMoveDown)
                Spacer()
                Button {
                    setHidden(!block.hidden, kind: block.kind)
                } label: {
                    Text.shell(block.hidden ? "Show" : "Hide")
                }
                .buttonStyle(.borderless)
                .accessibilityValue(name)
                .accessibilityIdentifier(
                    "native.overview." + (block.hidden ? "show." : "hide.") + block.kind.overviewID
                )
            }
            .accessibilityActions {
                if canMoveUp {
                    Button {
                        shift(block.kind, by: -1)
                    } label: {
                        Text.shell("Move up")
                    }
                }
                if canMoveDown {
                    Button {
                        shift(block.kind, by: 1)
                    } label: {
                        Text.shell("Move down")
                    }
                }
            }
        }

        private func moveMenu(_ block: DashboardBlock, name: Text, canMoveUp: Bool, canMoveDown: Bool) -> some View {
            Menu {
                Button {
                    relocate(block.kind, to: 0)
                } label: {
                    Text.shell("Move to top")
                }
                .disabled(!canMoveUp)
                Button {
                    shift(block.kind, by: -1)
                } label: {
                    Text.shell("Move up")
                }
                .disabled(!canMoveUp)
                Button {
                    shift(block.kind, by: 1)
                } label: {
                    Text.shell("Move down")
                }
                .disabled(!canMoveDown)
                Button {
                    relocate(block.kind, to: draft.count - 1)
                } label: {
                    Text.shell("Move to bottom")
                }
                .disabled(!canMoveDown)
            } label: {
                HStack(spacing: 4) {
                    name.foregroundStyle(Color.primary)
                    Image(systemName: "chevron.up.chevron.down").font(Font.allo(.footnote))
                }
                .frame(minHeight: 44)
            }
            .accessibilityLabel(Text.shell("Move block"))
            .accessibilityValue(name)
            .disabled(!canMoveUp && !canMoveDown)
        }

        private func setHidden(_ hidden: Bool, kind: DashboardBlockKind) {
            draft = draft.map { $0.kind == kind ? .init(kind: kind, hidden: hidden) : $0 }
        }

        private func shift(_ kind: DashboardBlockKind, by delta: Int) {
            guard let block = draft.first(where: { $0.kind == kind }) else { return }
            let peers = listed.filter { $0.hidden == block.hidden }
            guard let index = peers.firstIndex(where: { $0.kind == kind }) else { return }
            let target = max(0, min(peers.count - 1, index + delta))
            guard target != index, let destination = draft.firstIndex(where: { $0.kind == peers[target].kind }) else {
                return
            }
            relocate(kind, to: destination)
        }

        private func relocate(_ kind: DashboardBlockKind, to index: Int) {
            guard let old = draft.firstIndex(where: { $0.kind == kind }) else { return }
            let block = draft.remove(at: old)
            draft.insert(block, at: min(index, draft.count))
            let peers = listed.filter { $0.hidden == block.hidden }
            if let position = peers.firstIndex(where: { $0.kind == kind }) {
                let localizer = Localizer(locale: locale)
                let name = localizer(String.LocalizationValue(kind.overviewKey))
                AccessibilityNotification.Announcement(
                    localizer("Moved \(name) to position \(position + 1) of \(peers.count).")
                ).post()
            }
        }

        private func move(from source: IndexSet, to destination: Int) {
            var visible = draft.filter { !$0.hidden }
            visible.move(fromOffsets: source, toOffset: destination)
            draft = visible + draft.filter(\.hidden)
        }
    }
#endif
