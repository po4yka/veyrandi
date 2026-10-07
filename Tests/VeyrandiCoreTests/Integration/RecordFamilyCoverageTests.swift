import Foundation
import Testing
import VeyrandiCore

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

    private func review<Entity: DomainEntity>(
        of type: Entity.Type, families: Set<RecordFamily>
    ) throws -> () throws -> Void {
        let source = SpaceID()
        let destination = SpaceID()
        let reference = EntityPointer(ScopedReference<Entity>(spaceID: source, id: .init()))
        let archive = try EncryptedArchiveDescriptor(
            manifest: CoverageManifest(
                spaces: [source], families: families, includesDrafts: true, includesAttachments: true),
            formatID: "synthetic", payload: .init(formatID: "synthetic-encrypted", bytes: Data([1])),
            createdAt: Date())
        let review = try RestoreReview(
            metadata: .init(spaceID: destination), archive: archive.id, mode: .newSpace,
            selection: .init(sourceToDestination: [source: destination], references: [reference]))
        return { try review.validate(archive: archive) }
    }

    @Test("Device-local, credential-bound and sync-state records are never restored from an archive")
    func nonRestorableRecords() throws {
        let everything = Set(RecordFamily.allCases)
        let attempts: [() throws -> Void] = [
            try review(of: DeviceAuthorization.self, families: everything),
            try review(of: ReplicaCheckpoint.self, families: everything),
            try review(of: SyncConflict.self, families: everything),
            try review(of: KeyGrant.self, families: everything),
            try review(of: EncryptedEnvelope.self, families: everything),
            try review(of: FeedCheckpoint.self, families: everything),
            try review(of: ProviderProfile.self, families: everything),
            try review(of: StatisticalObservation.self, families: everything),
        ]
        for attempt in attempts {
            #expect(throws: DomainValidationError.scopeMismatch) { try attempt() }
        }
    }

    @Test("A statistical observation is a global dataset record that no archive family restores")
    func statisticalObservationIsGlobal() throws {
        let analysisOnly = try review(of: StatisticalObservation.self, families: [.analysis])
        #expect(throws: DomainValidationError.scopeMismatch) { try analysisOnly() }
        try review(of: CalculationSnapshot.self, families: [.analysis])()
    }

    @Test("User-held access records still restore with the access family")
    func restorableAccessRecords() throws {
        try review(of: SpaceMember.self, families: [.access])()
        try review(of: RecoveryDescriptor.self, families: [.access])()
    }
}
