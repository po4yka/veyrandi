#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativePayeeRuleList: View {
        @Environment(ShellState.self) private var shell
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @State private var payee: NativeCatalogEditorRoute?
        @State private var rule: RuleRoute?
        @State private var edited: RuleRoute?
        @State private var opened: EntityID<ClassificationRule>?
        @State private var playing: EntityID<ClassificationRule>?
        @State private var search = ""

        private static let searchFrom = 12

        private var term: String { search.trimmingCharacters(in: .whitespacesAndNewlines) }

        var body: some View {
            let payees = payees, rules = rules
            ScrollViewReader { proxy in
                LumenList {
                    if !term.isEmpty, rules.isEmpty, payees.isEmpty {
                        Section {
                            Text.shell("No matching payees or rules").foregroundStyle(Lumen.secondaryInk)
                        }
                    }
                    ruleSection(rules)
                    if term.isEmpty || !payees.isEmpty { payeeSection(payees) }
                }
                .sheet(
                    item: $rule, onDismiss: { showSaved(in: proxy) },
                    content: { NativeRuleEditor(value: $0.value, id: $0.id) })
            }
            .modifier(NativeCatalogSearch(query: $search, enabled: payees.count + rules.count > Self.searchFrom))
            .navigationTitle(Text.shell("Payees and rules")).navigationSubtitle(Text(verbatim: shell.space.name))
            .toolbarTitleDisplayMode(.inline)
            .sheet(item: $payee) { NativeCatalogEditor(route: $0) }
            .accessibilityIdentifier("native.payees.list")
        }

        @ViewBuilder private func ruleSection(_ rules: [(rule: ClassificationRule, summary: NativeRuleSummary)])
            -> some View
        {
            if term.isEmpty || !rules.isEmpty {
                Section {
                    if rules.isEmpty {
                        NativeRuleSlot { edit(nil) }
                    } else {
                        ForEach(rules, id: \.rule.id) { value in
                            NativeRuleRow(
                                rule: value.rule, summary: value.summary, open: opened == value.rule.id && !hidden,
                                plays: playing == value.rule.id, played: { playing = nil },
                                toggle: { if hidden { edit(value.rule) } else { toggle(value.rule) } },
                                edit: { edit(value.rule) }
                            )
                        }
                        Button {
                            edit(nil)
                        } label: {
                            Text.shell("Add a rule")
                        }
                        .buttonStyle(.actionCapsule).accessibilityIdentifier("native.rules.new").nativeWriteControl()
                    }
                } header: {
                    Text.shell("Rules").foregroundStyle(Color.primary)
                }
            }
        }

        private func payeeSection(_ payees: [Counterparty]) -> some View {
            Section {
                ForEach(payees, id: \.id) { value in
                    Button {
                        payee = .init(counterparty: value, locale: locale)
                    } label: {
                        NativePayeeRow(payee: value, categories: categories(of: value))
                    }
                    .buttonStyle(.lumenRowPress)
                    .alignmentGuide(.listRowSeparatorLeading) { $0[.leading] }
                    .accessibilityIdentifier("native.payees.item.\(value.id.rawValue.uuidString)")
                }
                HStack(spacing: 12) {
                    if payees.isEmpty { NativeRuleTile(mark: .symbol("storefront"), open: true) }
                    Button {
                        payee = .init(counterparty: nil, locale: locale)
                    } label: {
                        Text.shell("Add a payee")
                    }
                    .buttonStyle(.actionCapsule).accessibilityIdentifier("native.payees.new")
                }
                .nativeWriteControl()
            } header: {
                Text.shell("Payees").foregroundStyle(Color.primary)
            }
        }

        private var payees: [Counterparty] {
            (ledger.book?.catalog.counterparties ?? [])
                .filter { term.isEmpty || NativeNameMask.name($0.name, hidden: hidden).containsInSearch(term) }
                .sorted {
                    if $0.metadata.state.isActive != $1.metadata.state.isActive { return $0.metadata.state.isActive }
                    return $0.name.localizedStandardCompare($1.name) == .orderedAscending
                }
        }

        private var rules: [(rule: ClassificationRule, summary: NativeRuleSummary)] {
            guard let book = ledger.book, term.isEmpty || !hidden else { return [] }
            return book.catalog.rules
                .sorted {
                    if $0.metadata.state.isActive != $1.metadata.state.isActive { return $0.metadata.state.isActive }
                    if $0.rank != $1.rank { return $0.rank < $1.rank }
                    return $0.id.rawValue.uuidString < $1.id.rawValue.uuidString
                }
                .map { (rule: $0, summary: .init($0, in: book, hidden: hidden, locale: locale)) }
                .filter { term.isEmpty || $0.summary.matches(term) }
        }

        private func categories(of payee: Counterparty) -> [VeyrandiCore.Category] {
            guard !hidden, let book = ledger.book else { return [] }
            return NativeRuleSummary.categories(of: payee, in: book)
        }

        private func edit(_ value: ClassificationRule?) {
            let route = RuleRoute(value: value)
            edited = route
            rule = route
        }

        private func toggle(_ value: ClassificationRule) {
            let opens = opened != value.id
            withAnimation(reduceMotion ? nil : Motion.settle()) { opened = opens ? value.id : nil }
            if opens { play(value) }
        }

        private func showSaved(in proxy: ScrollViewProxy) {
            guard let edited, let saved = rules.first(where: { $0.rule.id == edited.rule })?.rule,
                saved != edited.value
            else { return }
            withAnimation(reduceMotion ? nil : Motion.settle()) { proxy.scrollTo(saved.id) }
            play(saved)
        }

        private func play(_ value: ClassificationRule) {
            guard value.metadata.state.isActive, !hidden, !reduceMotion, !ProcessInfo.processInfo.isLowPowerModeEnabled
            else { return }
            playing = value.id
        }

        private struct RuleRoute: Identifiable {
            let id = UUID()
            let value: ClassificationRule?
            var rule: EntityID<ClassificationRule> { value?.id ?? .init(id) }
        }
    }

    private struct NativePayeeRow: View {
        let payee: Counterparty
        let categories: [VeyrandiCore.Category]
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @Environment(\.dynamicTypeSize) private var textSize

        private static let shownCategories = 3

        private var name: String { NativeNameMask.name(payee.name, hidden: hidden) }

        var body: some View {
            Group {
                if textSize.isAccessibilitySize {
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 12) {
                            tile
                            Spacer(minLength: 0)
                            results
                        }
                        title
                    }
                } else {
                    HStack(spacing: 12) {
                        tile
                        title
                        Spacer(minLength: 8)
                        results
                    }
                }
            }
            .frame(minHeight: 44).contentShape(.rect)
        }

        private var tile: some View {
            NativeRuleTile(
                mark: .payee(name, locale: locale),
                side: textSize.isAccessibilitySize ? NativeRulePassage.largeMark : NativeRulePassage.mark)
        }

        private var title: some View {
            VStack(alignment: .leading, spacing: 4) {
                LumenWords(verbatim: name).foregroundStyle(Color.primary)
                if !payee.metadata.state.isActive {
                    Text.shell("Archived").font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                }
            }
        }

        private var results: some View {
            HStack(spacing: 12) {
                HStack(spacing: 4) {
                    ForEach(categories.prefix(Self.shownCategories), id: \.id) {
                        NativeEntityMark(identity: .of($0), form: .disc, discSize: 24)
                    }
                    if categories.count > Self.shownCategories {
                        Text(categories.count - Self.shownCategories, format: .number.sign(strategy: .always()))
                            .font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                    }
                }
                .accessibilityElement()
                .accessibilityLabel(Text(verbatim: categories.map(\.name).joined(separator: ", ")))
                .accessibilityHidden(categories.isEmpty)
                Image(systemName: "chevron.forward").font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                    .accessibilityHidden(true)
            }
        }
    }
#endif
