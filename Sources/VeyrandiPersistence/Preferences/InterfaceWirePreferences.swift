import VeyrandiApplication
import VeyrandiCore

struct InterfaceWirePreferences: Codable {
    let format: String
    let language: String
    let regionCode: String?
    let weekStart: String
    let revision: UInt64

    init(_ value: NativeInterfacePreferences) {
        format = "veyrandi-interface"
        language = value.language.rawValue
        regionCode = value.regionCode
        weekStart = value.weekStart.rawValue
        revision = value.revision.rawValue
    }

    func value() throws -> NativeInterfacePreferences {
        guard format == "veyrandi-interface", let language = NativeInterfaceLanguage(rawValue: language),
            let weekStart = NativeWeekStart(rawValue: weekStart)
        else {
            throw LedgerPersistenceError.invalidArchive
        }
        let choice = try NativeInterfacePreferences(
            language: language, regionCode: regionCode, weekStart: weekStart, revision: .init(revision))
        guard choice.regionCode == regionCode else { throw LedgerPersistenceError.invalidArchive }
        return choice
    }
}
