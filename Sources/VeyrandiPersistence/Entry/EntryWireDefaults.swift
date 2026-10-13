import VeyrandiApplication
import VeyrandiCore

struct EntryWireDefaults: Codable {
    let format: String
    let mode: String
    let units: [LedgerWireReference]
    let revision: UInt64
    init(_ value: NativeEntryDefaults) {
        format = "veyrandi-entry-defaults"
        mode = value.mode.rawValue
        units = value.defaultUnits.map(LedgerWireReference.init)
        revision = value.revision.rawValue
    }
    func value() throws -> NativeEntryDefaults {
        guard format == "veyrandi-entry-defaults", let mode = NativeEntryMode(rawValue: mode) else {
            throw LedgerPersistenceError.invalidArchive
        }
        return try .init(mode: mode, defaultUnits: units.map { $0.value() }, revision: .init(revision))
    }
}
