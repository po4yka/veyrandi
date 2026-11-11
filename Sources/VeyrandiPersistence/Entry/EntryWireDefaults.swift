import VeyrandiApplication
import VeyrandiCore

struct EntryWireDefaults: Codable {
    let format: String
    let mode: String
    let units: [LedgerWireReference]
    let categories: [LedgerWireReference]
    let dateMode: String
    let keypad: String
    let arithmetic: Bool
    let hiddenFields: [String]
    let revision: UInt64
    init(_ value: NativeEntryDefaults) {
        format = "veyrandi-entry-defaults"
        mode = value.mode.rawValue
        units = value.defaultUnits.map(LedgerWireReference.init)
        categories = value.defaultCategories.map(LedgerWireReference.init)
        dateMode = value.dateMode.rawValue; keypad = value.keypad.rawValue; arithmetic = value.arithmetic
        hiddenFields = value.hiddenFields.map(\.rawValue).sorted()
        revision = value.revision.rawValue
    }
    func value() throws -> NativeEntryDefaults {
        guard format == "veyrandi-entry-defaults", let mode = NativeEntryMode(rawValue: mode),
            let dateMode = NativeEntryDateMode(rawValue: dateMode), let keypad = NativeEntryKeypad(rawValue: keypad)
        else {
            throw LedgerPersistenceError.invalidArchive
        }
        let fields = hiddenFields.compactMap(NativeEntryOptionalField.init(rawValue:))
        guard fields.count == hiddenFields.count else { throw LedgerPersistenceError.invalidArchive }
        return try .init(
            mode: mode, defaultUnits: units.map { $0.value() }, defaultCategories: categories.map { $0.value() },
            dateMode: dateMode, keypad: keypad, arithmetic: arithmetic, hiddenFields: Set(fields),
            revision: .init(revision))
    }
}
