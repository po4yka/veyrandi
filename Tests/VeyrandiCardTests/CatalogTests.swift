import Foundation
import Testing

/// The compiled catalog omits English values that equal their key, so the test reads the source catalog.
@Test("Every catalog key has English and Russian values")
func catalogHasBothLanguages() throws {
    let url = URL(filePath: #filePath).deletingLastPathComponent()
        .appending(path: "../../Sources/VeyrandiUI/Resources/Localizable.xcstrings").standardized
    let catalog = try #require(try JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? [String: Any])
    let strings = try #require(catalog["strings"] as? [String: [String: Any]])
    #expect(strings.count > 40)
    for (key, entry) in strings {
        let localizations = entry["localizations"] as? [String: Any] ?? [:]
        #expect(localizations["en"] != nil, "No English value for \(key)")
        #expect(localizations["ru"] != nil, "No Russian value for \(key)")
    }
}
