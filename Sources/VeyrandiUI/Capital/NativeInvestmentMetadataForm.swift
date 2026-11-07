#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeInvestmentMetadataRoute: Identifiable {
        let id = UUID()
        let input: NativeInvestmentMetadataInput
        let basis: CalculationReadBasis
        let spaceName: String?
    }
    struct NativeInvestmentMetadataForm: View {
        @Environment(NativeLedgerSession.self) var ledger
        @Environment(\.dismiss) var dismiss
        @Environment(\.amountsHidden) var hidden
        @Environment(\.nativePalette) var palette
        @Environment(\.dynamicTypeSize) private var textSize
        let locale: Locale
        let sourceBasis: CalculationReadBasis
        let spaceName: String?
        @State var input: NativeInvestmentMetadataInput
        @State var pending: NativeInvestmentMetadataPrepared?
        @State var preparedAt: Date?
        @State var retained = false
        @State var busy = false
        @State var saved = false
        @State var failed = false
        @State var unknown = false
        @State var incompatiblePrecision = false
        @State var askDiscard = false
        @State var typed: String?
        @FocusState var focused: String?

        init(route: NativeInvestmentMetadataRoute, locale: Locale) {
            self.locale = locale; sourceBasis = route.basis; spaceName = route.spaceName
            _input = State(initialValue: route.input)
        }
        var body: some View {
            NavigationStack {
                Group {
                    if scopeChanged { unavailableScope } else if saved { completion } else { editor }
                }
                .navigationTitle(Text.shell("Edit asset details")).toolbarTitleDisplayMode(.inline)
                .toolbar {
                    if !saved && !scopeChanged {
                        ToolbarItem(placement: .cancellationAction) {
                            Button {
                                askDiscard = true
                            } label: {
                                Text.shell("Cancel")
                            }
                            .disabled(busy || unknown)
                        }
                        if focused != nil {
                            ToolbarItem(placement: .confirmationAction) {
                                Button {
                                    focused = nil
                                } label: {
                                    Text.shell("Done")
                                }
                                .accessibilityIdentifier("native.investment.asset.inputDone")
                            }
                        }
                    }
                }
            }
            .interactiveDismissDisabled(!saved && !scopeChanged)
            .onChange(of: focused) { _, _ in typed = nil }
            .onChange(of: hidden) { _, _ in
                focused = nil; typed = nil
            }
            .onChange(of: input) { _, _ in
                if pending == nil { failed = false; incompatiblePrecision = false }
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
        private var unavailableScope: some View {
            Form {
                Text.shell("Unavailable")
                Button {
                    dismiss()
                } label: {
                    Text.shell("Close")
                }
                .buttonStyle(.actionCapsule)
            }
        }
        private var editor: some View {
            ScrollViewReader { proxy in
                Form {
                    if inlineFeedback {
                        Section { feedback }.id(Self.feedbackID)
                    }
                    if let pending {
                        NativeInvestmentMetadataFacts(
                            value: pending, locale: locale, spaceName: spaceName, accepted: false)
                    } else {
                        fields
                    }
                }
                .accessibilityIdentifier("native.investment.asset.form")
                .safeAreaInset(edge: .bottom) {
                    VStack(spacing: 8) {
                        if !inlineFeedback {
                            VStack(alignment: .leading, spacing: 12) { feedback }.padding(.horizontal)
                        }
                        Button {
                            Task { await advance() }
                        } label: {
                            Text.shell(
                                retained
                                    ? (unknown ? "Check save status" : "Save asset details") : "Review asset details"
                            )
                            .font(.headline.weight(.bold)).foregroundStyle(ShellTint.ink(for: palette))
                            .frame(maxWidth: .infinity, minHeight: 44)
                        }
                        .buttonStyle(.borderedProminent)
                        .disabled(busy || ledger.isSaving || ledger.isLoading || (pending == nil && !hasInput))
                        .accessibilityIdentifier(
                            retained ? "native.investment.asset.save" : "native.investment.asset.review")
                    }
                    .padding().background(.background)
                }
                .onChange(of: inlineFeedback) { _, shown in
                    if shown { proxy.scrollTo(Self.feedbackID, anchor: .top) }
                }
            }
        }
        private static let feedbackID = "native.investment.asset.feedback"
        // A pinned failure covers about half the screen at accessibility sizes,
        // so there it scrolls with the Form, above the facts it asks to review.
        private var inlineFeedback: Bool { failed && textSize.isAccessibilitySize }
        @ViewBuilder private var feedback: some View {
            if incompatiblePrecision {
                Text.shell("Quantity precision does not fit existing holdings.")
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("native.investment.asset.incompatiblePrecision")
            } else if failed {
                Text.shell(unknown ? "Save status is unknown" : "Changes were not saved")
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("native.investment.asset.failure")
            }
            if failed && !unknown && pending != nil {
                Button {
                    Task { await discard(close: false) }
                } label: {
                    Text.shell("Review again")
                }
                .buttonStyle(.actionCapsule)
            }
        }
        private var completion: some View {
            Form {
                Text.shell("Asset details saved").accessibilityIdentifier("native.investment.asset.saved")
                if let pending, ledger.book?.journal.contains(where: { $0.command == pending.command }) == true {
                    NativeInvestmentMetadataFacts(value: pending, locale: locale, spaceName: spaceName, accepted: true)
                }
                Button {
                    dismiss()
                } label: {
                    Text.shell("Done")
                }
                .accessibilityIdentifier("native.investment.asset.done")
            }
        }
        private var hasInput: Bool {
            !input.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                && !input.unitName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }
    }
#endif
