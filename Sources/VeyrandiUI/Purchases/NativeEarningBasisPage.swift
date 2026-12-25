#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeEarningBasisPage: View {
        let session: NativePurchaseSession
        var onSaved: () -> Void = {}
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.locale) private var locale
        @Environment(\.nativeLifeSession) private var life
        @Environment(\.nativeCurrencySession) private var currencySession
        @Environment(\.amountsHidden) private var hidden
        @State private var pay = ""
        @State private var job: EntityID<Job>?

        private var jobs: [NativeJob] { life?.book?.jobs.filter { !$0.archived } ?? [] }

        private var currency: Currency? {
            session.book.settings.payPerHour?.currency ?? currencySession?.value?.reportingCurrency
                ?? ledger.book?.units.first(where: { $0.metadata.state.isActive })?.currency
        }

        private var typedRate: Money? {
            guard case .value(let rate) = NativePurchaseAmountInput.setting(pay, currency: currency, locale: locale)
            else { return nil }
            return rate
        }

        var body: some View {
            LumenForm {
                Section {
                    if !jobs.isEmpty {
                        LumenPicker(selection: $job) {
                            Text.shell("Typed rate").tag(EntityID<Job>?.none)
                            ForEach(jobs) {
                                Text(verbatim: NativeNameMask.name($0.name, hidden: hidden)).tag(Optional($0.id))
                            }
                        } label: {
                            Text.shell("Rate from")
                        }
                        .accessibilityIdentifier("native.earningBasis.job")
                    }
                    if job == nil {
                        LabeledContent {
                            Text(verbatim: currency?.code ?? "").foregroundStyle(Lumen.secondaryInk)
                        } label: {
                            NativePurchaseInputField(
                                label: "Hourly rate", value: $pay, identifier: "native.earningBasis.rate",
                                showsLabel: true, savedRevision: session.book.revision)
                        }
                    }
                } header: {
                    Text.shell(
                        "Costs can show as the work time you gave for them. Enter what you earn in one hour after tax.")
                } footer: {
                    if job == nil, !pay.isEmpty, typedRate == nil {
                        Text.shell("Enter a valid amount.").foregroundStyle(Lumen.secondaryInk)
                    } else {
                        Text.shell("8 hours of work are one work day.").foregroundStyle(Lumen.secondaryInk)
                    }
                }
            }
            .accessibilityIdentifier("native.earningBasis")
            .navigationTitle(Text.shell("Hourly rate")).toolbarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button {
                        Task { await save() }
                    } label: {
                        Text.shell("Save")
                    }
                    .disabled(job == nil && typedRate == nil)
                    .accessibilityIdentifier("native.earningBasis.save")
                }
            }
            .onAppear {
                pay = session.book.settings.payPerHour.map { LocalizedMoneyInput.text($0, locale: locale) } ?? ""
                job = jobs.first { $0.id == session.book.settings.payJob }?.id
            }
        }

        private func save() async {
            let selected = job
            let value = selected == nil ? typedRate : session.book.settings.payPerHour
            guard selected != nil || value != nil else { return }
            guard
                await session.update({
                    $0.settings.payPerHour = value
                    $0.settings.payJob = selected
                })
            else { return }
            onSaved()
        }
    }
#endif
