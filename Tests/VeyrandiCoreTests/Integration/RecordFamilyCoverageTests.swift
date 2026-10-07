import Foundation
import Testing

@Suite("Record family coverage")
struct RecordFamilyCoverageTests {
    private static var packageRoot: URL {
        URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent()
    }

    private static func swiftSources(under directory: URL) throws -> [String] {
        let files = try #require(
            FileManager.default.enumerator(at: directory, includingPropertiesForKeys: nil))
        return try files.compactMap { $0 as? URL }.filter { $0.pathExtension == "swift" }
            .map { try String(contentsOf: $0, encoding: .utf8) }
    }

    /// Names of the types that declare `DomainEntity` in their inheritance clause or in an extension.
    private static func entityNames(in sources: [String]) throws -> Set<String> {
        let declaration = try Regex(
            #"(?:struct|enum|class|actor|extension)\s+([A-Za-z_]\w*)\s*(?:<[^>{]*>)?\s*:[^{]*\bDomainEntity\b"#)
        return Set(
            sources.flatMap { source in
                source.matches(of: declaration).compactMap { match in
                    match.output[1].substring.map(String.init)
                }
            })
    }

    private static func targetCounts(in source: String) throws -> [String: Int] {
        let target = try Regex(#"isTarget\(([A-Za-z_]\w*)\.self\)"#)
        var counts: [String: Int] = [:]
        for match in source.matches(of: target) {
            if let name = match.output[1].substring { counts[String(name), default: 0] += 1 }
        }
        return counts
    }

    @Test("Every domain entity belongs to exactly one record family list")
    func everyEntityHasExactlyOneFamily() throws {
        let root = Self.packageRoot
        let entities = try Self.entityNames(
            in: Self.swiftSources(under: root.appendingPathComponent("Sources/VeyrandiCore")))
        let coverage = try String(
            contentsOf: root.appendingPathComponent(
                "Sources/VeyrandiCore/Domain/Integration/RecordFamilyCoverage.swift"), encoding: .utf8)
        let counts = try Self.targetCounts(in: coverage)

        #expect(entities.count > 100, "the scan found only \(entities.count) entities")
        let missing = entities.filter { counts[$0] == nil }.sorted()
        let repeated = counts.filter { $0.value > 1 }.keys.sorted()
        let unknown = counts.keys.filter { !entities.contains($0) }.sorted()
        #expect(missing.isEmpty, "entities without a family: \(missing)")
        #expect(repeated.isEmpty, "entities in more than one list: \(repeated)")
        #expect(unknown.isEmpty, "listed types that are not domain entities: \(unknown)")
    }
}
