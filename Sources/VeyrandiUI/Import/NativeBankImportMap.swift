#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// The map step: the sheet, the column of each field, the date, decimal, and sign conventions, the target
    /// account, the planned accounts, and the groups and categories that the import creates.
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
            Form {
                if let file = session.file {
                    fileSection(file)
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
                            session.step = .review
                        } label: {
                            Text.shell("Review \(preview.readyRows.count) records")
                        }
                        .disabled(session.isEvaluating || (preview.readyRows.isEmpty && preview.failedCount == 0))
                        .accessibilityIdentifier("native.import.next")
                    }
                }
            }
        }

        private func fileSection(_ file: NativeImportFile) -> some View {
            Section {
                LabeledContent {
                    Text(verbatim: file.name)
                } label: {
                    Text.shell("File")
                }
                if file.table.sheets.count > 1 {
                    Picker(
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
                    Picker(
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

        /// A code page has a name in the catalog. The Unicode forms leave no choice, so the map never lists them.
        static func encodingName(_ encoding: NativeTextEncoding) -> Text {
            switch encoding {
            case .windows1250: .shell("Central European (Windows-1250)")
            case .windows1251: .shell("Cyrillic (Windows-1251)")
            case .windows1252: .shell("Western (Windows-1252)")
            case .windows1253: .shell("Greek (Windows-1253)")
            case .windows1257: .shell("Baltic (Windows-1257)")
            case .utf8: Text(verbatim: "UTF-8")
            case .utf16: Text(verbatim: "UTF-16")
            }
        }

        private func columnsSection(_ sheet: NativeBankFileSheet) -> some View {
            Section {
                ForEach(Self.targets, id: \.0) { target, label in
                    Picker(selection: column(target)) {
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
                Picker(selection: $session.settings.dateFormat) {
                    ForEach(ImportMapping.dateFormats, id: \.self) { Text(verbatim: $0).tag($0) }
                } label: {
                    Text.shell("Date format")
                }
                Picker(selection: $session.settings.decimalSeparator) {
                    Text.shell("Full stop: 1.50").tag(".")
                    Text.shell("Comma: 1,50").tag(",")
                } label: {
                    Text.shell("Decimal separator")
                }
                Picker(selection: $session.settings.expenseSign) {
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
                Picker(selection: $session.settings.target) {
                    Text.shell("None").tag(EntityID<AccountUnit>?.none)
                    ForEach(session.units, id: \.unit.id) { item in
                        Text(verbatim: "\(item.name), \(item.unit.currency.code)").tag(Optional(item.unit.id))
                    }
                } label: {
                    Text.shell("Account for rows without an account")
                }
                .accessibilityIdentifier("native.import.target")
                Picker(selection: $session.settings.currency) {
                    Text.shell("None").tag(Currency?.none)
                    ForEach(Self.currencies, id: \.code) { Text(verbatim: $0.code).tag(Optional($0)) }
                } label: {
                    Text.shell("Currency of rows without a currency")
                }
            } header: {
                Text.shell("Accounts")
            }
        }

        @ViewBuilder private func ambiguitySection(_ groups: [NativeImportAmbiguousAccount]) -> some View {
            if !groups.isEmpty, let book = session.ledger.book {
                Section {
                    ForEach(groups) { group in
                        let units = session.units.filter { group.candidates.contains($0.unit.account.id) }
                        Picker(
                            selection: Binding(
                                get: { session.settings.ambiguousAccounts[group.id] },
                                set: { session.settings.ambiguousAccounts[group.id] = $0 }
                            )
                        ) {
                            Text.shell("Choose an account").tag(EntityID<AccountUnit>?.none)
                            ForEach(units, id: \.unit.id) { item in
                                Text(verbatim: ambiguityLabel(item.unit, name: item.name, in: book))
                                    .tag(Optional(item.unit.id))
                            }
                        } label: {
                            Text(verbatim: group.name)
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
                (try? NativeAccountUnitLabel.text(
                    for: .init(spaceID: book.spaceID, id: unit.id), in: book, hidden: true, locale: locale))
                ?? localizer("Unavailable")
            guard !hidden else { return numbered }
            let identity = "\(name) · \(numbered)"
            guard let opening = book.openings.first(where: { $0.accountUnit.id == unit.id }) else { return identity }
            return "\(identity) · \(localizer("Opening balance")) \(localizer.money(opening.amount))"
        }

        static let currencies: [Currency] = Locale.commonISOCurrencyCodes.compactMap { try? Currency(code: $0) }

        private func column(_ target: NativeImportTarget) -> Binding<String?> {
            Binding(
                get: { session.settings.columns[target] },
                set: { header in
                    for (other, value) in session.settings.columns where value == header && other != target {
                        session.settings.columns[other] = nil
                    }
                    session.settings.columns[target] = header
                })
        }
    }
#endif
