#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeInvestmentOpeningRoute: Identifiable {
        let id = UUID()
        let input: NativeInvestmentOpeningCorrectionInput
        let original: NativeInvestmentOpeningValues
        let asset: InvestmentAsset
        let basis: CalculationReadBasis
        let spaceName: String?
    }
    struct NativeInvestmentOpeningForm: View {
        @Environment(\.nativeOverviewReferenceDate) var referenceDate
        @Environment(NativeLedgerSession.self) var ledger
        @Environment(\.dismiss) var dismiss
        @Environment(\.amountsHidden) var hidden
        @Environment(\.verticalSizeClass) private var verticalSizeClass
        @Environment(\.dynamicTypeSize) private var textSize
        @Environment(\.nativePalette) var palette
        let locale: Locale
        let asset: InvestmentAsset
        let sourceBasis: CalculationReadBasis
        let spaceName: String?
        @State var input: NativeInvestmentOpeningCorrectionInput
        @State var quantityText: String
        @State var ownershipText: String
        @State var costText: String
        @State var knownCost: Bool
        @State var pending: NativeInvestmentOpeningPrepared?
        @State var preparedAt: Date?
        @State var originalAccount: Account?
        @State var retained = false
        @State var busy = false
        @State var saved = false
        @State var failed = false
        @State var unknown = false
        @State var unsupported = false
        @State var askDiscard = false
        @State var typed: String?
        @FocusState var focused: String?
        init(route: NativeInvestmentOpeningRoute, locale: Locale) {
            self.locale = locale; asset = route.asset; sourceBasis = route.basis; spaceName = route.spaceName
            _input = State(initialValue: route.input)
            _quantityText = State(initialValue: Self.text(route.original.quantity, locale: locale))
            _ownershipText = State(initialValue: Self.text(route.original.ownershipPercent, locale: locale))
            _costText = State(initialValue: route.original.cost.map { Self.text($0.amount, locale: locale) } ?? "")
            _knownCost = State(initialValue: route.original.cost != nil)
        }
        private static func text(_ value: ExactDecimal, locale: Locale) -> String {
            // No group separator: the strict parser reads only groups of three.
            value.decimalValue.formatted(.number.locale(locale).grouping(.never).precision(.fractionLength(0...128)))
        }
        var body: some View {
            NavigationStack {
                Group { if saved { completion } else { editor } }
                    .navigationTitle(Text.shell("Edit investment opening")).toolbarTitleDisplayMode(.inline)
                    .toolbar {
                        if !saved {
                            ToolbarItem(placement: .cancellationAction) {
                                Button {
                                    askDiscard = true
                                } label: {
                                    Text.shell("Cancel")
                                }
                                .disabled(busy || unknown)
                            }
                            if usesToolbarDone { inputActions.toolbarContent }
                        }
                    }
            }
            .interactiveDismissDisabled(!saved)
            .onChange(of: focused) { _, _ in typed = nil }
            .onChange(of: hidden) { _, _ in
                focused = nil; typed = nil
            }
            .confirmationDialog(Text.shell("Discard these changes?"), isPresented: $askDiscard) {
                Button(role: .destructive) {
                    Task { await discard(close: true) }
                } label: {
                    Text.shell("Discard changes")
                }
                Button(role: .cancel) {
                } label: {
                    Text.shell("Keep editing")
                }
            }
        }
        private var editor: some View {
            ScrollViewReader { proxy in
                Form {
                    if inlineFeedback {
                        Section { reviewFeedback }.id(Self.feedbackID)
                    }
                    if let pending {
                        NativeInvestmentOpeningFacts(
                            value: pending, originalAccount: originalAccount, locale: locale, spaceName: spaceName)
                    } else {
                        fields
                    }
                    if unsupported {
                        Text.shell("Opening changes need another correction route.")
                    } else if failed && pending == nil {
                        Text.shell(unknown ? "Save status is unknown" : "Changes were not saved")
                    }
                }
                .accessibilityIdentifier("native.investment.opening.form")
                .safeAreaInset(edge: .bottom) {
                    VStack(spacing: 8) {
                        if !inlineFeedback {
                            VStack(alignment: .leading, spacing: 12) { reviewFeedback }
                                .padding(.horizontal)
                        }
                        if !usesToolbarSave { inputActions }
                    }
                    .background(.background)
                }
                .onChange(of: inlineFeedback) { _, shown in
                    if shown { proxy.scrollTo(Self.feedbackID, anchor: .top) }
                }
                .onScrollGeometryChange(for: CGSize.self) { geometry in
                    geometry.visibleRect.size
                } action: { _, _ in
                    if let focused { proxy.scrollTo(focused, anchor: .center) }
                }
            }
        }

        private static let feedbackID = "native.investment.opening.feedback"

        // A pinned failure footer covers about half the screen at accessibility sizes,
        // so it scrolls with the Form there, above the original facts it asks to review.
        private var inlineFeedback: Bool {
            failed && pending != nil && textSize.isAccessibilitySize
        }

        @ViewBuilder private var reviewFeedback: some View {
            if failed && pending != nil {
                Text.shell(unknown ? "Save status is unknown" : "Changes were not saved")
                    .fixedSize(horizontal: false, vertical: true)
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

        private var usesToolbarDone: Bool {
            focused != nil && (verticalSizeClass == .compact || textSize.isAccessibilitySize)
        }

        private var usesToolbarSave: Bool {
            focused != nil && verticalSizeClass == .compact
        }

        private var inputActions: NativeInvestmentInputActions<some View, some View> {
            NativeInvestmentInputActions(
                showsFooterDone: focused != nil && !usesToolbarDone, saveInToolbar: usesToolbarSave,
                doneIdentifier: "native.investment.opening.inputDone", done: { focused = nil },
                regularSave: regularSave, compactSave: compactSave)
        }

        private var regularSave: some View {
            Button {
                Task { await advance() }
            } label: {
                Text.shell(
                    retained ? (unknown ? "Check save status" : "Save") : "Review opening changes"
                )
                .font(.headline.weight(.bold)).foregroundStyle(ShellTint.ink(for: palette))
                .frame(maxWidth: .infinity, minHeight: 44)
            }
            .buttonStyle(.borderedProminent)
            .disabled(
                busy || ledger.isSaving || ledger.isLoading || unsupported || (pending == nil && parsed == nil)
            )
            .accessibilityIdentifier(
                retained ? "native.investment.opening.save" : "native.investment.opening.review"
            )
        }

        private var compactSave: some View {
            Button {
                Task { await advance() }
            } label: {
                Text.shell(
                    retained ? (unknown ? "Check save status" : "Save") : "Review opening changes"
                )
            }
            .frame(minWidth: 44, minHeight: 44).contentShape(Rectangle())
            .disabled(busy || ledger.isSaving || ledger.isLoading || unsupported || (pending == nil && parsed == nil))
            .accessibilityIdentifier(retained ? "native.investment.opening.save" : "native.investment.opening.review")
        }

        private var completion: some View {
            Form {
                Text.shell("Opening corrected").accessibilityIdentifier("native.investment.opening.saved")
                if let pending, ledger.book?.journal.contains(where: { $0.command == pending.command }) == true {
                    NativeInvestmentOpeningFacts(
                        value: pending, originalAccount: originalAccount, locale: locale, spaceName: spaceName)
                }
                Button {
                    dismiss()
                } label: {
                    Text.shell("Done")
                }
                .accessibilityIdentifier("native.investment.opening.done")
            }
        }
    }
#endif
