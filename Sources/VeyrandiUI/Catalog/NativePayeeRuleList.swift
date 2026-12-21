#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativePayeeRuleList: View {
        @Environment(ShellState.self) private var shell
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @State private var payee: NativeCatalogEditorRoute?
        @State private var rule: RuleRoute?
        var body: some View {
            LumenList {
                Section { Text(verbatim: shell.space.name) }
                payeeSection
                ruleSection
            }
            .navigationTitle(Text.shell("Payees and rules")).toolbarTitleDisplayMode(.inline)
            .sheet(item: $payee) { NativeCatalogEditor(route: $0) }
            .sheet(item: $rule) { NativeRuleEditor(value: $0.value, id: $0.id) }
            .accessibilityIdentifier("native.payees.list")
        }
        private var payeeSection: some View {
            Section {
                ForEach(ledger.book?.catalog.counterparties ?? [], id: \.id) { value in
                    Button {
                        payee = .init(counterparty: value, locale: locale)
                    } label: {
                        HStack {
                            VStack(alignment: .leading) {
                                Text(verbatim: NativeNameMask.name(value.name, hidden: hidden))
                                if !value.metadata.state.isActive { Text.shell("Archived") }
                            }
                            Spacer()
                            Image(systemName: "chevron.forward").font(Font.allo(.footnote)).accessibilityHidden(true)
                        }.frame(minHeight: 44).contentShape(Rectangle())
                    }.buttonStyle(.plain).accessibilityIdentifier(
                        "native.payees.item.\(value.id.rawValue.uuidString)")
                }
                Button {
                    payee = .init(counterparty: nil, locale: locale)
                } label: {
                    Text.shell("Add a payee")
                }
                .buttonStyle(.actionCapsule).accessibilityIdentifier("native.payees.new").nativeWriteControl()
            } header: {
                Text.shell("Payees").foregroundStyle(Color.primary)
            }
        }
        private var ruleSection: some View {
            Section {
                ForEach(rules, id: \.id) { value in
                    Button {
                        rule = .init(value: value)
                    } label: {
                        HStack {
                            NativeRuleCommandContent(value: value)
                            Spacer()
                            Image(systemName: "chevron.forward").font(Font.allo(.footnote)).accessibilityHidden(true)
                        }.frame(minHeight: 44).contentShape(Rectangle())
                    }.buttonStyle(.plain).accessibilityIdentifier(
                        "native.rules.item.\(value.id.rawValue.uuidString)")
                }
                Button {
                    rule = .init(value: nil)
                } label: {
                    Text.shell("Add a rule")
                }
                .buttonStyle(.actionCapsule).accessibilityIdentifier("native.rules.new").nativeWriteControl()
            } header: {
                Text.shell("Rules").foregroundStyle(Color.primary)
            }
        }
        private var rules: [ClassificationRule] {
            (ledger.book?.catalog.rules ?? []).sorted {
                if $0.rank != $1.rank { return $0.rank < $1.rank }
                return $0.id.rawValue.uuidString < $1.id.rawValue.uuidString
            }
        }
        private struct RuleRoute: Identifiable { let id = UUID(); let value: ClassificationRule? }
    }
#endif
