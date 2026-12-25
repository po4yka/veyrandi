#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeOverviewWorkInsightDetail: View {
        @Environment(\.nativeOverviewContentSession) private var content
        @Environment(\.nativeOverviewRouteRoot) private var routeRoot
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(ShellState.self) private var shell
        @Environment(\.nativeLifeSession) private var life
        @Environment(\.nativeOwnLifeSession) private var own
        @Environment(\.nativeCurrencySession) private var currency
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.dismiss) private var dismiss
        @State private var editing = false
        @State private var removing = false
        @State private var removalRevision: Revision?
        @State private var failed = false

        private var state: NativeWorkComparisonState {
            NativeWorkComparisonState(
                content: content, life: life, own: own, ledger: ledger,
                rates: currency?.value?.activeRates ?? [], referenceDate: referenceDate)
        }

        var body: some View {
            LumenList {
                if let value = content?.value {
                    let state = state
                    Section {
                        NativeOverviewWorkValues(state: state, sentence: true)
                        if routeRoot == .analytics,
                            let scope = state.askScope(ledger: ledger, referenceDate: referenceDate)
                        {
                            NativeAskAboutButton(scope: scope, subject: "Work equivalent")
                                .accessibilityIdentifier("native.analytics.insight.ask")
                        }
                    }
                    if let gap = state.gap { setup(gap) }
                    if let resolved = state.resolved { basis(resolved) }
                    Section {
                        if !shell.capturedSpace.isPersonal {
                            Text.shell("Uses your own jobs and pay")
                                .accessibilityIdentifier("native.overview.insight.own")
                        }
                        Text.shell("Work equivalents are estimates.")
                    }
                    .font(Font.allo(.footnote)).foregroundStyle(OverviewColors.secondaryLabel)
                    if value.workInsight != nil {
                        Button(role: .destructive) {
                            removalRevision = value.revision
                            removing = true
                        } label: {
                            Text.shell("Remove insight")
                        }
                        .buttonStyle(.actionCapsule)
                        .accessibilityIdentifier("native.overview.insight.remove").nativeWriteControl()
                    }
                }
                if failed { Text.shell("The change could not be saved. Try again.") }
            }
            .navigationTitle(Text.shell("Work equivalent"))
            .toolbarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        editing = true
                    } label: {
                        Text.shell("Edit")
                    }
                    .disabled(content?.value == nil)
                    .accessibilityIdentifier("native.overview.insight.edit")
                }
            }
            .sheet(isPresented: $editing) { NativeOverviewWorkInsightEditor(original: state.inputs, now: ledger.now()) }
            .confirmationDialog(Text.shell("Remove this insight?"), isPresented: $removing) {
                Button(role: .destructive) {
                    Task {
                        guard let removalRevision else { failed = true; return }
                        if await content?.saveWorkInsight(nil, expectedRevision: removalRevision) == true {
                            dismiss()
                        } else {
                            failed = true
                        }
                    }
                } label: {
                    Text.shell("Remove insight")
                }
            }
            .accessibilityIdentifier("native.overview.insight.detail")
        }

        @ViewBuilder private func setup(_ gap: NativeWorkGap) -> some View {
            Section {
                if shell.capturedSpace.isPersonal, gap == .job {
                    NavigationLink(value: ShellRoute.lifeTools(root: routeRoot, spaceID: ledger.spaceID.rawValue)) {
                        Text.shell("Add a job")
                    }
                    .accessibilityIdentifier("native.overview.insight.setup")
                } else if shell.capturedSpace.isPersonal, let job = gap.job {
                    NavigationLink(
                        value: ShellRoute.job(root: routeRoot, spaceID: ledger.spaceID.rawValue, jobID: job.rawValue)
                    ) {
                        Text.shell("Open the job")
                    }
                    .accessibilityIdentifier("native.overview.insight.setup")
                } else {
                    Button {
                        editing = true
                    } label: {
                        Text.shell("Change the inputs")
                    }
                    .buttonStyle(.actionCapsule)
                    .accessibilityIdentifier("native.overview.insight.setup")
                }
            }
        }

        private func basis(_ resolved: NativeWorkResolved) -> some View {
            Section {
                if hidden {
                    Text.shell("Amounts are hidden")
                } else {
                    LabeledContent {
                        Text(verbatim: Localizer(locale: locale).money(resolved.cost))
                            .foregroundStyle(Lumen.secondaryInk)
                    } label: {
                        Text.shell("Purchase price")
                    }
                    ForEach(resolved.bases, id: \.self) { basis in
                        LabeledContent {
                            Text(verbatim: amount(basis, stated: resolved.isStated))
                                .foregroundStyle(Lumen.secondaryInk)
                        } label: {
                            if basis.name.isEmpty {
                                Text.shell(resolved.pay == .gross ? "Gross earnings" : "Net earnings")
                            } else {
                                Text(verbatim: basis.name)
                            }
                        }
                    }
                    if let paid = resolved.paidHours {
                        LabeledContent {
                            Text(verbatim: hours(paid)).foregroundStyle(Lumen.secondaryInk)
                        } label: {
                            Text.shell("Paid hours")
                        }
                    }
                }
                NativeOverviewDateRange(period: resolved.inputs.period)
                formula(resolved).font(Font.allo(.footnote)).foregroundStyle(OverviewColors.secondaryLabel)
                Text.shell("These personal inputs do not record income or a purchase.")
                    .font(Font.allo(.footnote)).foregroundStyle(OverviewColors.secondaryLabel)
            } header: {
                Text.shell("Calculation basis").foregroundStyle(Lumen.secondaryInk)
            }
        }

        private func formula(_ resolved: NativeWorkResolved) -> Text {
            switch (resolved.isStated, resolved.pay) {
            case (true, .gross):
                Text.shell(
                    "Work hours equal purchase price divided by the average gross pay an hour of the chosen jobs.")
            case (true, .net):
                Text.shell("Work hours equal purchase price divided by the average net pay an hour of the chosen jobs.")
            case (false, .gross):
                Text.shell("Work hours equal purchase price divided by gross earnings, multiplied by paid hours.")
            case (false, .net):
                Text.shell("Work hours equal purchase price divided by net earnings, multiplied by paid hours.")
            }
        }

        private func amount(_ basis: NativeWorkBasis, stated: Bool) -> String {
            let localizer = Localizer(locale: locale)
            guard stated else { return localizer.money(basis.earnings) }
            guard let shown = basis.shownPerHour else { return "" }
            let text = localizer.money(shown.money)
            return localizer("\(shown.isRounded ? "≈\u{00A0}" + text : text) an hour")
        }

        private func hours(_ value: ExactRational) -> String {
            guard let shown = value.quantizedIfRepresentable(scale: 2) else { return "" }
            let text = shown.value.decimalValue.formatted(.number.locale(locale).precision(.fractionLength(0...2)))
            return shown.wasRounded ? "≈\u{00A0}" + text : text
        }
    }
#endif
