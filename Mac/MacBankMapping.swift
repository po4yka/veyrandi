import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

struct MacBankMapping: View {
    @Bindable var session: NativeBankImportSession
    let file: NativeImportFile

    private static let columns: [(NativeImportTarget, LocalizedStringKey)] = [
        (.date, "Date"), (.amount, "Amount"), (.currency, "Currency"), (.account, "Account"),
        (.transfer, "Transfer"), (.accountType, "Account type"), (.category, "Category"),
        (.group, "Group"), (.payee, "Payee"), (.note, "Note"), (.repeat, "Repeat"),
    ]

    var body: some View {
        Form {
            options
            Section("Columns") {
                ForEach(Self.columns, id: \.0) { field, label in
                    Picker(label, selection: $session.settings.columns[field]) {
                        Text("None").tag(String?.none)
                        ForEach(file.table.sheets[session.settings.sheet].headers, id: \.self) { header in
                            Text(verbatim: header).tag(Optional(header))
                        }
                    }
                }
            }
            if let preview = session.preview {
                accounts(preview)
                if !preview.repeats.isEmpty {
                    Section("Repeat") {
                        ForEach(preview.repeats) { plan in
                            Toggle(isOn: $session.settings.repeating[contains: plan.id]) {
                                Text(verbatim: plan.name)
                            }
                        }
                    }
                }
            }
        }.formStyle(.grouped)
    }

    private var options: some View {
        Section {
            if file.table.sheets.count > 1 {
                Picker("Sheet", selection: Binding(get: { session.settings.sheet }, set: session.selectSheet)) {
                    ForEach(file.table.sheets.indices, id: \.self) { index in
                        Text(verbatim: file.table.sheets[index].name).tag(index)
                    }
                }
            }
            if file.encodings.count > 1 {
                Picker(
                    "Encoding",
                    selection: Binding(
                        get: { file.table.encoding ?? .utf8 },
                        set: { code in Task { await session.selectEncoding(code) } })
                ) {
                    ForEach(file.encodings, id: \.self) { code in
                        Text(verbatim: code.rawValue.uppercased()).tag(code)
                    }
                }
            }
            account
            formats
        }
    }

    private var account: some View {
        Group {
            Picker("Default account", selection: $session.settings.target) {
                Text("None").tag(EntityID<AccountUnit>?.none)
                ForEach(session.units, id: \.unit.id) { unit, name in
                    Text(verbatim: name + " · " + unit.currency.code).tag(Optional(unit.id))
                }
            }
            Picker("Default currency", selection: $session.settings.currency) {
                Text("None").tag(Currency?.none)
                ForEach(Currency.supportedCodes, id: \.self) { code in
                    Text(verbatim: code).tag(Currency(isoCode: code))
                }
            }
        }
    }

    @ViewBuilder private var formats: some View {
        Picker("Date format", selection: $session.settings.dateFormat) {
            ForEach(ImportMapping.dateFormats, id: \.self) { Text(verbatim: $0).tag($0) }
        }
        if session.settings.otherDateOrder != nil {
            Label("Check the date order. More than one format fits.", systemImage: "exclamationmark.triangle")
                .font(.footnote)
        }
        Picker("Decimal separator", selection: $session.settings.decimalSeparator) {
            Text(verbatim: ".").tag(".")
            Text(verbatim: ",").tag(",")
        }
        Picker("Expenses", selection: $session.settings.expenseSign) {
            Text("Negative amounts").tag(ImportExpenseSign.negative)
            Text("Positive amounts").tag(ImportExpenseSign.positive)
        }
    }

    @ViewBuilder private func accounts(_ preview: NativeImportPreview) -> some View {
        ForEach(preview.ambiguousAccounts) { group in
            Picker(selection: $session.settings.ambiguousAccounts[group.id]) {
                Text("None").tag(EntityID<AccountUnit>?.none)
                let units = session.units.filter { group.candidates.contains($0.unit.account.id) }
                ForEach(units, id: \.unit.id) { unit, name in
                    Text(
                        verbatim: name + " · " + unit.currency.code + " · "
                            + String(unit.id.rawValue.uuidString.prefix(6))
                    )
                    .tag(Optional(unit.id))
                }
            } label: {
                Text(verbatim: group.name)
            }
        }
        ForEach(preview.accounts) { plan in
            let edit = Binding(
                get: {
                    session.settings.accountEdits[plan.key]
                        ?? .init(name: plan.name, type: plan.type, choice: plan.choice)
                },
                set: { session.settings.accountEdits[plan.key] = $0 })
            Section {
                Picker("Account", selection: edit.choice) {
                    Text("Create account").tag(NativeImportAccountChoice.create)
                    Text("Default account").tag(NativeImportAccountChoice.target)
                    Text("Skip").tag(NativeImportAccountChoice.skip)
                }
                if edit.wrappedValue.choice == .create {
                    TextField("Account name", text: edit.name)
                    Picker("Account type", selection: edit.type) {
                        ForEach(AccountType.allCases, id: \.self) { type in
                            Text(MacEntryForm.label(type)).tag(type)
                        }
                    }
                }
            } header: {
                Text(verbatim: plan.sourceName)
            }
        }
    }
}

extension Set where Element == String {
    subscript(contains value: String) -> Bool {
        get { contains(value) }
        set {
            if newValue { insert(value) } else { remove(value) }
        }
    }
}
