#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeLifeMoneyRow: View {
        let title: LocalizedStringKey
        let value: Money?
        var missing: LocalizedStringKey = "Unavailable"
        var identifier = ""
        var estimated = false
        var time: (shown: String, spoken: String)?
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden

        var body: some View {
            LabeledContent {
                Group {
                    if hidden {
                        Text.shell("Amounts are hidden")
                    } else if let time {
                        Text(verbatim: time.shown).monospacedDigit().accessibilityLabel(Text(verbatim: time.spoken))
                    } else if let value {
                        let shown = Localizer(locale: locale).money(value)
                        Text(verbatim: (estimated && !value.isZero ? "≈\u{00A0}" : "") + shown).monospacedDigit()
                    } else {
                        Text.shell(missing)
                    }
                }
                .foregroundStyle(Lumen.secondaryInk)
            } label: {
                Text.shell(title)
            }
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier(identifier)
        }
    }

    struct NativeLifeToolsLink: View {
        let root: RootDestination
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeLifeSession) private var life

        @Environment(\.locale) private var locale

        private var kept: String {
            guard let book = life?.book else { return "" }
            let localizer = Localizer(locale: locale)
            var kinds: [String] = []
            if book.shoppingLists.contains(where: { !$0.archived }) { kinds.append(localizer("Shopping lists")) }
            if book.weekendWindows.contains(where: { !$0.archived }) { kinds.append(localizer("Weekend budgets")) }
            if book.jobs.contains(where: { !$0.archived }) { kinds.append(localizer("Jobs")) }
            if book.habits.contains(where: { !$0.archived }) { kinds.append(localizer("Habits")) }
            if book.ownedItems.contains(where: { !$0.archived }) { kinds.append(localizer("Owned items")) }
            return kinds.formatted(.list(type: .and, width: .narrow).locale(locale))
        }

        var body: some View {
            if life != nil {
                NavigationLink(value: ShellRoute.lifeTools(root: root, spaceID: ledger.spaceID.rawValue)) {
                    NativePlanningLinkLabel(title: "Life tools", icon: .tools) {
                        if !kept.isEmpty { Text(verbatim: kept) }
                    }
                }
                .accessibilityIdentifier("native.life.open")
            }
        }
    }

    @MainActor
    enum NativeLifeFormat {
        static func range(_ value: FinancialDateRange, locale: Locale) -> String {
            [value.start, value.end].map { NativePlanText.day($0, locale: locale) }
                .joined(separator: "\u{2009}\u{2013}\u{2009}")
        }

        static func input(_ money: Money, locale: Locale) -> String {
            money.amount.decimalValue.formatted(
                .number.locale(locale).grouping(.never).precision(.fractionLength(money.currency.minorUnits)))
        }

        static func units(_ book: LedgerBook?) -> [(unit: AccountUnit, name: String)] {
            guard let book else { return [] }
            let accounts = Dictionary(book.accounts.map { ($0.id, $0) }) { first, _ in first }
            return book.units.compactMap { unit in
                guard unit.metadata.state.isActive, let account = accounts[unit.account.id],
                    account.metadata.state.isActive
                else { return nil }
                return (unit, account.name + " \u{00B7} " + unit.currency.code)
            }
            .sorted { $0.name < $1.name }
        }

        static func currencies(_ book: LedgerBook?, fallback: Currency?) -> [Currency] {
            var seen: Set<String> = []
            let found = units(book).map(\.unit.currency) + (fallback.map { [$0] } ?? [])
            return found.filter { seen.insert($0.code).inserted }
        }

        static func name(_ text: String) -> String? {
            DomainText.label(text, maximumLength: 80)
        }

        static func hours(_ value: ExactRational, locale: Locale) -> String {
            guard let rounded = value.quantizedValueIfRepresentable(using: .hundredths) else { return "" }
            return rounded.decimalValue.formatted(.number.locale(locale).precision(.fractionLength(0...2)))
        }

        static func decimal(_ value: ExactDecimal, locale: Locale) -> String {
            value.decimalValue.formatted(.number.locale(locale).grouping(.never))
        }

        static func scaled(_ value: ExactDecimal, times factor: Int64 = 1, over divisor: Int64 = 1) -> ExactDecimal? {
            value.scaledIfRepresentable(times: factor, over: divisor)
        }

        static func parseDecimal(_ text: String, locale: Locale, empty: ExactDecimal) -> ExactDecimal? {
            guard let parsed = parseOptionalDecimal(text, locale: locale) else { return nil }
            return parsed ?? empty
        }

        static func parseOptionalDecimal(_ text: String, locale: Locale) -> ExactDecimal?? {
            let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else { return .some(nil) }
            guard
                let value = NativeLocalizedDecimalInput.value(
                    trimmed, maximumFractionDigits: 6, localeIdentifier: locale.identifier),
                !value.isNegative
            else { return nil }
            return .some(value)
        }

        static func optionalText(_ text: String) -> String? {
            let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
            return trimmed.isEmpty ? nil : trimmed
        }
    }

    struct NativeLifePrimaryButton: View {
        let title: LocalizedStringKey
        var role: ButtonRole?
        let identifier: String
        let action: () -> Void

        var body: some View {
            Button(role: role, action: action) {
                Text.shell(title).shellTintInk(overspend: role == .destructive)
                    .frame(maxWidth: .infinity, minHeight: 44)
            }
            .lumenPrimaryAction(overspend: role == .destructive)
            .accessibilityIdentifier(identifier)
        }
    }

    struct NativeLifeRetry: Identifiable {
        let id = UUID()
        let edit: (inout NativeLifeBook) throws -> Void
    }

    extension NativeLifeSession {
        func write(_ edit: @escaping (inout NativeLifeBook) throws -> Void) async -> NativeLifeRetry? {
            await update(edit) ? nil : NativeLifeRetry(edit: edit)
        }
    }

    extension View {
        func nativeLifeWriteFailure(_ retry: Binding<NativeLifeRetry?>, session: NativeLifeSession?) -> some View {
            alert(
                Text.shell("Could not save"),
                isPresented: Binding(get: { retry.wrappedValue != nil }, set: { if !$0 { retry.wrappedValue = nil } }),
                presenting: retry.wrappedValue
            ) { failed in
                Button {
                    Task { @MainActor in retry.wrappedValue = await session?.write(failed.edit) }
                } label: {
                    Text.shell("Retry")
                }
                Button(role: .cancel) {
                } label: {
                    Text.shell("Cancel")
                }
            } message: { _ in
                Text.shell("Nothing was changed. Try again.")
            }
        }
    }

    struct NativeLifeAmountField: View {
        let title: LocalizedStringKey
        @Binding var text: String
        let identifier: String
        var keyboard: UIKeyboardType = .decimalPad
        var wrapsHint = false
        @Environment(\.amountsHidden) private var hidden
        @FocusState private var focused: Bool
        @State private var display = NativeRetainedNameInput()

        var body: some View {
            if wrapsHint {
                ZStack(alignment: .topLeading) {
                    if text.isEmpty {
                        Text.shell(title).foregroundStyle(Lumen.secondaryInk).accessibilityHidden(true)
                    }
                    field { Text(verbatim: "").foregroundStyle(Lumen.secondaryInk) }
                        .frame(maxHeight: .infinity, alignment: .top)
                        .accessibilityLabel(Text.shell(title))
                }
            } else {
                field { Text.shell(title).foregroundStyle(Lumen.secondaryInk) }
            }
        }

        private func field(prompt: () -> Text) -> some View {
            TextField(
                text: Binding(
                    get: { display.text(text, hidden: hidden, focused: focused) },
                    set: { value in
                        if let replacement = display.replace(value, hidden: hidden, focused: focused) {
                            text = replacement
                        }
                    })
            ) {
                prompt()
            }
            .fieldKeyboard(keyboard)
            .focused($focused)
            .onChange(of: focused) { display.reset() }
            .onChange(of: hidden) { display.reset() }
            .accessibilityIdentifier(identifier)
        }
    }
#endif
