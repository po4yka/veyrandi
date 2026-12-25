#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeBankImportMap: View {
        @Bindable var session: NativeBankImportSession
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden

        static let targets: [(NativeImportTarget, LocalizedStringKey)] = [
            (.date, "Date"), (.amount, "Amount"), (.currency, "Currency"), (.account, "Account"),
            (.accountType, "Account type"), (.category, "Category"), (.group, "Group"), (.payee, "Payee"),
            (.note, "Note"), (.repeat, "Repeat"),
        ]

        var body: some View {
            LumenForm {
                if let file = session.file {
                    fileSection(file)
                    if asksAccountFirst {
                        Section {
                            NativeBankImportTarget(session: session)
                        } header: {
                            Text.shell("Which account is this file from?")
                        }
                    }
                    columnsSection(file.table.sheets[min(session.settings.sheet, file.table.sheets.count - 1)])
                }
                formatSection
                accountSection
                if let preview = session.preview {
                    ambiguitySection(preview.ambiguousAccounts)
                    NativeBankImportAccounts(session: session, plans: preview.accounts)
                    NativeBankImportCatalog(preview: preview)
                    Section {
                        Button {
                            session.showReview()
                        } label: {
                            if preview.readyRows.isEmpty {
                                Text.shell("Review rows")
                            } else {
                                Text.shell("Review \(preview.readyRows.count) records")
                            }
                        }
                        .buttonStyle(.actionCapsule)
                        .disabled(session.isEvaluating || (preview.readyRows.isEmpty && missing != nil))
                        .accessibilityIdentifier("native.import.next")
                    } footer: {
                        if let missing {
                            Text.shell(missing).accessibilityIdentifier("native.import.missing")
                        }
                    }
                }
            }
        }

        private var asksAccountFirst: Bool { session.column(for: .account) == nil }

        private var missing: LocalizedStringKey? {
            if session.column(for: .date) == nil { return "Choose the date column in Columns." }
            if session.column(for: .amount) == nil { return "Choose the amount column in Columns." }
            return session.needsAccount ? "Choose the account for these rows." : nil
        }

        private func fileSection(_ file: NativeImportFile) -> some View {
            Section {
                LabeledContent {
                    Text(verbatim: file.name).foregroundStyle(Lumen.secondaryInk)
                } label: {
                    Text.shell("File")
                }
                if file.table.sheets.count > 1 {
                    LumenPicker(
                        selection: Binding(get: { session.settings.sheet }, set: { session.selectSheet($0) })
                    ) {
                        ForEach(file.table.sheets.indices, id: \.self) { index in
                            Text(verbatim: file.table.sheets[index].name).tag(index)
                        }
                    } label: {
                        Text.shell("Sheet")
                    }
                }
                if file.encodings.count > 1, let encoding = file.table.encoding {
                    LumenPicker(
                        selection: Binding(
                            get: { encoding }, set: { choice in Task { await session.selectEncoding(choice) } })
                    ) {
                        ForEach(file.encodings, id: \.self) { Self.encodingName($0).tag($0) }
                    } label: {
                        Text.shell("Text encoding")
                    }
                    .disabled(session.isReading)
                    .accessibilityIdentifier("native.import.encoding")
                }
            } footer: {
                if file.table.formulaCount > 0 {
                    Text.shell("Formula cells use the value saved in the workbook.")
                }
            }
        }

        private static let standardNames: [NativeTextEncoding: String] = [
            .utf8: "UTF-8", .utf16: "UTF-16", .gb18030: "GB18030", .shiftJIS: "Shift_JIS",
            .windows1256: "Windows-1256", .iso88592: "ISO-8859-2",
            .iso88596: "ISO-8859-6", .windows874: "Windows-874 (TIS-620)",
            .iso88598: "ISO-8859-8", .windows1255: "Windows-1255",
        ]

        static func encodingName(_ encoding: NativeTextEncoding) -> Text {
            switch encoding {
            case .windows1250: .shell("Central European (Windows-1250)")
            case .windows1251: .shell("Cyrillic (Windows-1251)")
            case .windows1252: .shell("Western (Windows-1252)")
            case .windows1253: .shell("Greek (Windows-1253)")
            case .windows1257: .shell("Baltic (Windows-1257)")
            default: Text(verbatim: standardNames[encoding] ?? encoding.rawValue)
            }
        }

        private func columnsSection(_ sheet: NativeBankFileSheet) -> some View {
            Section {
                ForEach(Self.targets, id: \.0) { target, label in
                    LumenPicker(selection: column(target)) {
                        Text.shell("Not used").tag(String?.none)
                        ForEach(sheet.headers, id: \.self) { header in
                            Text(verbatim: header).tag(String?.some(header))
                        }
                    } label: {
                        Text.shell(label)
                    }
                    .accessibilityIdentifier("native.import.column.\(target.rawValue)")
                }
            } header: {
                Text.shell("Columns")
            }
        }

        private var formatSection: some View {
            Section {
                LumenPicker(selection: $session.settings.dateFormat) {
                    ForEach(ImportMapping.dateFormats, id: \.self) { Text(verbatim: $0).tag($0) }
                } label: {
                    Text.shell("Date format")
                }
                LumenPicker(selection: $session.settings.decimalSeparator) {
                    Text.shell("Period: 1.50").tag(".")
                    Text.shell("Comma: 1,50").tag(",")
                } label: {
                    Text.shell("Decimal separator")
                }
                LumenPicker(selection: $session.settings.expenseSign) {
                    Text.shell("Negative amounts are expenses").tag(ImportExpenseSign.negative)
                    Text.shell("Positive amounts are expenses").tag(ImportExpenseSign.positive)
                } label: {
                    Text.shell("Amount sign")
                }
            } header: {
                Text.shell("Format")
            } footer: {
                if let other = session.settings.otherDateOrder {
                    Text.shell("These dates also read as \(other). Check the date format.")
                        .accessibilityIdentifier("native.import.dateAmbiguity")
                }
            }
        }

        private var accountSection: some View {
            Section {
                if !asksAccountFirst { NativeBankImportTarget(session: session) }
                LumenPicker(selection: $session.settings.currency) {
                    Text.shell("None").tag(Currency?.none)
                    ForEach(Self.currencies, id: \.code) { Text(verbatim: $0.code).tag(Optional($0)) }
                } label: {
                    Text.shell("Currency of rows without a currency")
                }
            } header: {
                Text.shell(asksAccountFirst ? "Currency" : "Accounts")
            }
        }

        static let currencies: [Currency] = Locale.commonISOCurrencyCodes.compactMap(Currency.init(supportedCode:))

        private func column(_ target: NativeImportTarget) -> Binding<String?> {
            Binding(
                get: { session.column(for: target) },
                set: { session.selectColumn($0, for: target) })
        }
    }

    extension NativeBankImportMap {
        @ViewBuilder private func ambiguitySection(_ groups: [NativeImportAmbiguousAccount]) -> some View {
            if !groups.isEmpty, let book = session.ledger.book {
                Section {
                    ForEach(groups) { group in
                        let units = session.units.filter { group.candidates.contains($0.unit.account.id) }
                        LumenPicker(
                            selection: Binding(
                                get: { session.accountUnit(for: group.id) },
                                set: { session.selectAccountUnit($0, for: group.id) }
                            )
                        ) {
                            Text.shell("Choose an account").tag(EntityID<AccountUnit>?.none)
                            ForEach(units, id: \.unit.id) { item in
                                Text(
                                    verbatim: ambiguityLabel(
                                        item.unit, name: NativeNameMask.name(item.name, hidden: hidden), in: book)
                                )
                                .tag(Optional(item.unit.id))
                            }
                        } label: {
                            Text(verbatim: NativeNameMask.name(group.name, hidden: hidden))
                        }
                        .accessibilityIdentifier("native.import.ambiguousAccount.\(group.id)")
                    }
                } header: {
                    Text.shell("Choose an account")
                }
            }
        }

        private func ambiguityLabel(_ unit: AccountUnit, name: String, in book: LedgerBook) -> String {
            let localizer = Localizer(locale: locale)
            let numbered =
                (NativeAccountUnitLabel.textIfInBook(
                    for: .init(spaceID: book.spaceID, id: unit.id), in: book, hidden: true, locale: locale))
                ?? localizer("Unavailable")
            guard !hidden else { return numbered }
            let identity = "\(name) · \(numbered)"
            guard let opening = book.openings.first(where: { $0.accountUnit.id == unit.id }) else { return identity }
            return "\(identity) · \(localizer("Opening balance")) \(localizer.money(opening.amount))"
        }
    }

    struct NativeBankImportTarget: View {
        @Bindable var session: NativeBankImportSession
        @Environment(\.amountsHidden) private var hidden

        var body: some View {
            LumenPicker(selection: $session.settings.target) {
                Text.shell("Choose an account").tag(EntityID<AccountUnit>?.none)
                ForEach(session.units, id: \.unit.id) { item in
                    let name = NativeNameMask.name(item.name, hidden: hidden)
                    Text(verbatim: "\(name), \(item.unit.currency.code)").tag(Optional(item.unit.id))
                }
            } label: {
                Text.shell(
                    session.column(for: .account) == nil ? "Account" : "Account for rows without an account")
            }
            .accessibilityIdentifier("native.import.target")
        }
    }
#endif
