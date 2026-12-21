#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeInvestmentTradeForm: View {
        @Environment(\.nativeOverviewReferenceDate) var referenceDate
        @Environment(NativeLedgerSession.self) var ledger
        @Environment(\.dismiss) var dismiss
        @Environment(\.amountsHidden) var hidden
        @Environment(\.nativePalette) var palette
        @Environment(\.dynamicTypeSize) private var textSize
        let locale: Locale
        let spaceName: String?
        @State var input: NativeInvestmentTradeInput
        @State var quantityText = ""
        @State var grossText = ""
        @State var feeText = ""
        @State var pending: NativeInvestmentTradePrepared?
        @State var retained = false
        @State var lotQuantities: [EntityID<CostLot>: String] = [:]
        @State var busy = false
        @State var saved = false
        @State var failed = false
        @State var blocked = false
        @State var unknown = false
        @State var askDiscard = false
        @State var typed: String?
        @FocusState var focused: String?
        init(input: NativeInvestmentTradeInput, locale: Locale, spaceName: String?) {
            self.locale = locale; self.spaceName = spaceName; _input = State(initialValue: input)
        }
        var body: some View {
            NavigationStack {
                Group {
                    if saved { completion } else { editor }
                }
                .navigationTitle(Text.shell("Record trade")).toolbarTitleDisplayMode(.inline)
                .toolbar {
                    if !saved {
                        ToolbarItem(placement: .cancellationAction) {
                            Button {
                                askDiscard = true
                            } label: {
                                Text.shell("Cancel")
                            }.disabled(busy || unknown)
                        }
                        if focused != nil {
                            ToolbarItem(placement: .confirmationAction) {
                                Button {
                                    focused = nil
                                } label: {
                                    Text.shell("Done")
                                }
                                .accessibilityIdentifier("native.investment.trade.inputDone")
                            }
                        }
                    }
                }
            }
            .interactiveDismissDisabled(!saved)
            .onChange(of: hidden) { _, _ in
                focused = nil; typed = nil
            }
            .onChange(of: focused) { _, _ in typed = nil }
            .confirmationDialog(Text.shell("Discard these changes?"), isPresented: $askDiscard) {
                Button(role: .destructive) {
                    Task { await discard(close: true) }
                } label: {
                    Text.shell("Discard changes")
                }
            }
        }
        private var editor: some View {
            ScrollViewReader { proxy in
                LumenForm {
                    if inlineFeedback {
                        Section { feedback }.lumenSectionID(Self.feedbackID)
                    }
                    if let pending {
                        NativeInvestmentTradeFacts(value: pending, locale: locale, spaceName: spaceName)
                    } else {
                        fields
                    }
                }
                .accessibilityIdentifier("native.investment.trade.form")
                .safeAreaBar(edge: .bottom) {
                    VStack(spacing: 8) {
                        if !inlineFeedback {
                            VStack(alignment: .leading, spacing: 12) { feedback }.padding(.horizontal)
                        }
                        saveButton
                    }
                    .padding()
                }
                .onChange(of: inlineFeedback) { _, shown in
                    if shown { proxy.scrollTo(Self.feedbackID, anchor: .top) }
                }
            }
        }
        private static let feedbackID = "native.investment.trade.feedback"
        private var inlineFeedback: Bool { failed && textSize.isAccessibilitySize }
        @ViewBuilder private var feedback: some View {
            if failed {
                Text.shell(
                    unknown
                        ? "Save status is unknown" : blocked ? "Reverse later trades first." : "Changes were not saved"
                )
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("native.investment.trade.failure")
                if !unknown {
                    Button {
                        Task { await discard(close: false) }
                    } label: {
                        Text.shell("Review again")
                    }
                    .buttonStyle(.actionCapsule)
                }
            }
        }
        private var saveButton: some View {
            Button {
                Task { await advance() }
            } label: {
                Text.shell(retained ? (unknown ? "Check save status" : "Save trade") : "Review trade")
                    .font(Font.allo(.body, weight: .medium)).foregroundStyle(ShellTint.ink(for: palette))
                    .frame(maxWidth: .infinity, minHeight: 44)
            }
            .lumenPrimaryAction()
            .disabled(
                busy || ledger.isSaving || ledger.isLoading
                    || (pending == nil
                        && (parsed == nil || input.unit == nil || input.date <= input.source.position.basis.asOf
                            || input.date > input.cutoff))
            )
            .accessibilityIdentifier(
                retained ? "native.investment.trade.save" : "native.investment.trade.review"
            )
        }
        private var completion: some View {
            LumenForm {
                Text.shell("Trade saved").accessibilityIdentifier("native.investment.trade.saved")
                if let pending, ledger.book?.accepted(pending.command) == true {
                    NativeInvestmentTradeFacts(value: pending, locale: locale, spaceName: spaceName)
                }
                Button {
                    dismiss()
                } label: {
                    Text.shell("Done")
                }
                .accessibilityIdentifier("native.investment.trade.done")
            }
        }
    }
#endif
