#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// A labeled exact amount. Hidden mode shows "Amounts are hidden" with no value or sign; a nil value shows
    /// `missing`.
    struct NativeLifeMoneyRow: View {
        let title: LocalizedStringKey
        let value: Money?
        var missing: LocalizedStringKey = "Unavailable"
        var identifier = ""
        /// Marks an estimate with the ≈ sign.
        var estimated = false
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden

        var body: some View {
            LabeledContent {
                Group {
                    if hidden {
                        Text.shell("Amounts are hidden")
                    } else if let value {
                        let shown = Localizer(locale: locale).money(value)
                        Text(verbatim: (estimated ? "≈\u{00A0}" : "") + shown).monospacedDigit()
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

    /// The Planning and Capital row that opens Life tools. It shows only when the life book is mounted.
    struct NativeLifeToolsLink: View {
        let root: RootDestination
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeLifeSession) private var life

        var body: some View {
            if life != nil {
                Section {
                    NavigationLink(value: ShellRoute.lifeTools(root: root, spaceID: ledger.spaceID.rawValue)) {
                        Text.shell("Life tools")
                    }
                    .accessibilityIdentifier("native.life.open")
                }
            }
        }
    }

    /// Days, amount text, and the account and category choices of the life tools.
    @MainActor
    enum NativeLifeFormat {
        static func day(_ value: FinancialDate) -> String {
            NativeFinancialDay.display(value)?.formatted(.dateTime.day().month().year()) ?? ""
        }

        static func range(_ value: FinancialDateRange) -> String {
            day(value.start) + "\u{2009}\u{2013}\u{2009}" + day(value.end)
        }

        /// An exact amount as editable text in the locale, without group separators.
        static func input(_ money: Money, locale: Locale) -> String {
            money.amount.decimalValue.formatted(
                .number.locale(locale).grouping(.never).precision(.fractionLength(money.currency.minorUnits)))
        }

        /// Active account units, by account name and then currency.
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

        /// The currencies of active account units, then `fallback` when no unit has it.
        static func currencies(_ book: LedgerBook?, fallback: Currency?) -> [Currency] {
            var seen: Set<String> = []
            let found = units(book).map(\.unit.currency) + (fallback.map { [$0] } ?? [])
            return found.filter { seen.insert($0.code).inserted }
        }

        /// The trimmed name, or nil when it is empty or longer than 80 characters.
        static func name(_ text: String) -> String? {
            DomainText.label(text, maximumLength: 80)
        }

        /// Hours with up to two decimal digits in the locale.
        static func hours(_ value: ExactRational, locale: Locale) -> String {
            guard let policy = try? DecimalQuantization(scale: 2),
                let rounded = try? value.quantized(using: policy).value
            else { return "" }
            return rounded.decimalValue.formatted(.number.locale(locale).precision(.fractionLength(0...2)))
        }

        /// An exact decimal as editable text in the locale, without group separators.
        static func decimal(_ value: ExactDecimal, locale: Locale) -> String {
            value.decimalValue.formatted(.number.locale(locale).grouping(.never))
        }

        /// `value` times `factor`, divided by `divisor`. Six decimal digits of input stay exact for the factors in use.
        static func scaled(_ value: ExactDecimal, times factor: Int64 = 1, over divisor: Int64 = 1) -> ExactDecimal? {
            guard let policy = try? DecimalQuantization(scale: 10) else { return nil }
            return try? ExactRational(value).multiplied(by: ExactRational(ExactDecimal(integer: factor)))
                .divided(by: ExactRational(ExactDecimal(integer: divisor))).quantized(using: policy).value
        }

        /// A decimal of zero or more. Empty text gives `empty`; invalid text gives nil.
        static func parseDecimal(_ text: String, locale: Locale, empty: ExactDecimal) -> ExactDecimal? {
            guard let parsed = parseOptionalDecimal(text, locale: locale) else { return nil }
            return parsed ?? empty
        }

        /// The outer nil is invalid text; an inner nil is empty text.
        static func parseOptionalDecimal(_ text: String, locale: Locale) -> ExactDecimal?? {
            let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else { return .some(nil) }
            guard
                let value = try? NativeLocalizedDecimalInput.parse(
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

    /// The bottom actions of a life form: one primary button with a 44 point target.
    struct NativeLifePrimaryButton: View {
        let title: LocalizedStringKey
        var role: ButtonRole?
        let identifier: String
        let action: () -> Void

        var body: some View {
            Button(role: role, action: action) {
                Text.shell(title).frame(maxWidth: .infinity, minHeight: 44)
            }
            .buttonStyle(.borderedProminent)
            .accessibilityIdentifier(identifier)
        }
    }

    /// A direct life-book write that did not save: the same edit runs again on Retry.
    struct NativeLifeRetry: Identifiable {
        let id = UUID()
        let edit: (inout NativeLifeBook) throws -> Void
    }

    extension NativeLifeSession {
        /// Runs a direct write that is not reviewed. A failed save, or a tap while another save runs, returns a retry
        /// of the same edit for the "Could not save" alert.
        func write(_ edit: @escaping (inout NativeLifeBook) throws -> Void) async -> NativeLifeRetry? {
            await update(edit) ? nil : NativeLifeRetry(edit: edit)
        }
    }

    extension View {
        /// The failure alert of a direct life-book write: "Could not save", "Nothing was changed. Try again.", and
        /// Retry. VoiceOver reads the alert when it opens.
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

    /// An amount text field that follows hidden mode: while amounts are hidden, a prefilled value is not shown, and
    /// typed digits show only in the focused field. An untouched field keeps its stored text.
    struct NativeLifeAmountField: View {
        let title: LocalizedStringKey
        @Binding var text: String
        let identifier: String
        @Environment(\.amountsHidden) private var hidden
        @FocusState private var focused: Bool
        @State private var typed = false

        var body: some View {
            TextField(
                text: Binding(
                    get: { !hidden || (focused && typed) ? text : "" },
                    set: { value in
                        guard !hidden || focused else { return }
                        typed = true
                        text = value
                    })
            ) {
                Text.shell(title)
            }
            .keyboardType(.decimalPad)
            .focused($focused)
            .accessibilityIdentifier(identifier)
        }
    }
#endif
