import VeyrandiApplication
import VeyrandiCore

struct InterfaceWirePreferences: Codable {
    let format: String
    let language: String
    let regionCode: String?
    let revision: UInt64

    init(_ value: NativeInterfacePreferences) {
        format = "veyrandi-interface"
        language = value.language.rawValue
        regionCode = value.regionCode
        revision = value.revision.rawValue
    }

    func value() throws -> NativeInterfacePreferences {
        guard format == "veyrandi-interface", let language = NativeInterfaceLanguage(rawValue: language) else {
            throw LedgerPersistenceError.invalidArchive
        }
        let choice = try NativeInterfacePreferences(
            language: language, regionCode: regionCode, revision: .init(revision))
        guard choice.regionCode == regionCode else { throw LedgerPersistenceError.invalidArchive }
        return choice
    }
}
