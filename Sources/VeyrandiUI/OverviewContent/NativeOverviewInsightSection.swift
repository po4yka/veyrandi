#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeOverviewInsightSection: View {
        @Environment(\.nativeOverviewContentSession) private var content
        @Environment(\.amountsHidden) private var hidden
        @State private var creating = false

        var body: some View {
            VStack(alignment: .leading, spacing: 16) {
                Text.shell("Insight").font(.title2.bold()).accessibilityAddTraits(.isHeader)
                if let work = content?.value?.workInsight {
                    NavigationLink {
                        NativeOverviewWorkInsightDetail()
                    } label: {
                        VStack(alignment: .leading, spacing: 16) {
                            Label {
                                if hidden { Text.shell("Work equivalent") } else { Text(verbatim: work.name) }
                            } icon: {
                                Image(systemName: "laptopcomputer")
                            }
                            .font(.headline)
                            NativeOverviewWorkValues(work: work)
                            Text.shell("Open the insight").foregroundStyle(.tint).font(.headline)
                                .padding(.horizontal, 16).padding(.vertical, 12)
                                .background(.background, in: Capsule())
                        }
                        .padding(20)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(.quinary, in: RoundedRectangle(cornerRadius: 26))
                        .foregroundStyle(.primary)
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("native.overview.insight.open")
                } else {
                    Text.shell("Compare a purchase price with your net earnings and paid hours.")
                        .foregroundStyle(.secondary)
                    Button {
                        creating = true
                    } label: {
                        Text.shell("Set up work equivalent")
                    }
                    .buttonStyle(.actionCapsule).disabled(content?.value == nil)
                    .accessibilityIdentifier("native.overview.insight.new")
                }
            }
            .sheet(isPresented: $creating) { NativeOverviewWorkInsightEditor(original: nil) }
        }
    }

    struct NativeOverviewWorkValues: View {
        let work: NativeOverviewWorkInsight
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeOverviewContentSession) private var content
        @Environment(\.nativeCurrencySession) private var currency
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        private var result: FinancialCalculationResult<FinancialEquivalent>? {
            guard let content, let read = ledger.financialRead,
                let today = NativeFinancialDay.from(referenceDate ?? Date()),
                (try? content.scope.require(read)) != nil
            else { return nil }
            return try? work.calculate(read: read, cutoff: today, rates: currency?.value?.activeRates ?? [])
        }

        private var shownHours: QuantizedDecimal? {
            try? result?.value?.workHours?.quantized(using: .init(scale: 2))
        }

        private var progress: Double? {
            guard let share = result?.value?.incomePeriods,
                let amount = try? share.quantized(using: .init(scale: 6))
            else { return nil }
            return min(1, max(0, NSDecimalNumber(decimal: amount.value.decimalValue).doubleValue))
        }
        private var incomeEquivalent: String? {
            guard let ratio = result?.value?.incomePeriods,
                let shown = try? ratio.quantized(using: .init(scale: 2))
            else { return nil }
            let value = shown.value.decimalValue.formatted(.number.locale(locale).precision(.fractionLength(0...2)))
            return (shown.wasRounded ? "≈\u{00A0}" : "") + value
        }

        var body: some View {
            VStack(alignment: .leading, spacing: 12) {
                if hidden {
                    Text.shell("Amounts are hidden")
                } else if let shown = shownHours {
                    let formatted = shown.value.decimalValue.formatted(
                        .number.locale(locale).precision(.fractionLength(0...2)))
                    Text.shell("Work hours").font(.subheadline).foregroundStyle(.secondary)
                    Text(verbatim: shown.wasRounded ? "≈\u{00A0}" + formatted : formatted)
                        .font(VeyrandiTypography.font(.hero))
                        .accessibilityIdentifier("native.overview.insight.hours")
                    if let progress {
                        ProgressView(value: progress).tint(.primary).accessibilityHidden(true)
                    }
                    if let incomeEquivalent {
                        Text.shell("\(incomeEquivalent) of the supplied period's net earnings").foregroundStyle(
                            .secondary)
                    }
                    Text.shell("Based on your supplied net earnings and paid hours.").foregroundStyle(.secondary)
                } else {
                    Text.shell("The work equivalent is incomplete. Check the inputs and exchange rates.")
                }
                NativeOverviewDateRange(period: work.period).font(.subheadline).foregroundStyle(.secondary)
            }
        }
    }

    struct NativeOverviewWorkInsightDetail: View {
        @Environment(\.nativeOverviewContentSession) private var content
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.dismiss) private var dismiss
        @State private var editing = false
        @State private var removing = false
        @State private var removalRevision: Revision?
        @State private var failed = false
        var body: some View {
            List {
                if let value = content?.value, let work = value.workInsight {
                    Section { NativeOverviewWorkValues(work: work) }
                    basis(work)
                    Button(role: .destructive) {
                        removalRevision = value.revision
                        removing = true
                    } label: {
                        Text.shell("Remove insight")
                    }
                    .accessibilityIdentifier("native.overview.insight.remove")
                } else {
                    Text.shell("No saved work equivalent")
                }
                if failed { Text.shell("The change could not be saved. Try again.") }
            }
            .navigationTitle(Text.shell("Work equivalent"))
            .toolbarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button {
                        editing = true
                    } label: {
                        Text.shell("Edit")
                    }
                    .disabled(content?.value?.workInsight == nil)
                    .accessibilityIdentifier("native.overview.insight.edit")
                }
            }
            .sheet(isPresented: $editing) { NativeOverviewWorkInsightEditor(original: content?.value?.workInsight) }
            .confirmationDialog(Text.shell("Remove this insight?"), isPresented: $removing) {
                Button(role: .destructive) {
                    Task {
                        guard let removalRevision else { failed = true; return }
                        if await content?.saveWorkInsight(nil, expectedRevision: removalRevision) == true {
                            dismiss()
                        } else { failed = true }
                    }
                } label: {
                    Text.shell("Remove insight")
                }
            }
            .accessibilityIdentifier("native.overview.insight.detail")
        }
        private func basis(_ work: NativeOverviewWorkInsight) -> some View {
            Section {
                if hidden {
                    Text.shell("Amounts are hidden")
                } else {
                    LabeledContent {
                        Text(verbatim: Localizer(locale: locale).money(work.cost))
                    } label: {
                        Text.shell("Purchase price")
                    }
                    LabeledContent {
                        Text(verbatim: Localizer(locale: locale).money(work.netPay))
                    } label: {
                        Text.shell("Net earnings")
                    }
                    LabeledContent {
                        Text(
                            work.paidHours.decimalValue,
                            format: .number.locale(locale).precision(.fractionLength(0...128)))
                    } label: {
                        Text.shell("Paid hours")
                    }
                }
                NativeOverviewDateRange(period: work.period)
                Text.shell("Work hours equal purchase price divided by net earnings, multiplied by paid hours.")
                    .font(.footnote).foregroundStyle(.secondary)
                Text.shell("These personal inputs do not record income or a purchase.")
                    .font(.footnote).foregroundStyle(.secondary)
            } header: {
                Text.shell("Calculation basis")
            }
        }
    }
#endif
