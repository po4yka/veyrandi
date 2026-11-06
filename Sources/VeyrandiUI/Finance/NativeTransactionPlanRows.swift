#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// The payments that still need a record. A row opens the payment, where Record and the other actions are.
    struct NativeTransactionPlanRows: View {
        let plans: [NativeOccurrence]

        var body: some View {
            Section {
                ForEach(plans) { NativeTransactionPlanRow(plan: $0) }
            } header: {
                Text.shell("Planned payments are not paid yet").textCase(nil)
            }
        }
    }

    /// The row owns its sheet: a List does not present a sheet that is attached to a Section.
    private struct NativeTransactionPlanRow: View {
        let plan: NativeOccurrence
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @State private var isOpen = false

        private var text: NativeRepeatingPaymentText { .init(locale: locale, hidden: hidden) }

        var body: some View {
            Button {
                isOpen = true
            } label: {
                HStack(alignment: .firstTextBaseline) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(verbatim: text.name(plan.name))
                        Text(verbatim: text.date(plan.dueDate) + " · " + text.status(plan.status))
                            .font(.caption)
                            .foregroundStyle(
                                Color("ShellSecondaryLabel", bundle: VeyrandiTypography.localizationBundle))
                    }
                    Spacer(minLength: 12)
                    Text(verbatim: text.amount(plan)).monospacedDigit()
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("native.transactions.plan.\(plan.id)")
            .sheet(isPresented: $isOpen) {
                NavigationStack {
                    NativeOccurrenceSheet(plan: plan.plan, slot: plan.slot)
                        .toolbar {
                            ToolbarItem(placement: .confirmationAction) {
                                Button {
                                    isOpen = false
                                } label: {
                                    Text.shell("Done")
                                }
                                .accessibilityIdentifier("native.transactions.plan.done")
                            }
                        }
                }
            }
        }
    }

    /// The last searches of this space, to run again or remove. They last until the app closes.
    struct NativeTransactionRecentSearches: View {
        let searches: [String]
        let run: (String) -> Void
        let remove: (String) -> Void
        let clear: () -> Void

        var body: some View {
            Section {
                ForEach(searches, id: \.self) { search in
                    HStack {
                        Button {
                            run(search)
                        } label: {
                            Label {
                                Text(verbatim: search)
                            } icon: {
                                Image(systemName: "clock.arrow.circlepath")
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .contentShape(Rectangle())
                        }
                        .accessibilityIdentifier("native.transactions.recent")
                        Button {
                            remove(search)
                        } label: {
                            Image(systemName: "xmark").font(.caption.weight(.semibold))
                                .frame(minWidth: 44, minHeight: 44)
                                .contentShape(Rectangle())
                        }
                        .accessibilityLabel(Text.shell("Remove recent search \(search)"))
                        .accessibilityIdentifier("native.transactions.recent.remove")
                    }
                    .buttonStyle(.plain)
                }
                Button(action: clear) { Text.shell("Clear recent") }
                    .buttonStyle(.actionCapsule)
                    .accessibilityIdentifier("native.transactions.recent.clear")
            } header: {
                Text.shell("Recent searches").textCase(nil)
            }
        }
    }
#endif
