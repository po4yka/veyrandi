import Foundation
import Testing
import VeyrandiCore

/// The declared names sort Alpha before Zeta; the stable tags sort the other way.
private struct AlphaRecord: DomainEntity {
    static let stableTag = "z.last"
}

private struct ZetaRecord: DomainEntity {
    static let stableTag = "a.first"
}

@Suite("Entity stable tags")
struct EntityStableTagTests {
    private func pointers(in space: SpaceID) -> [EntityPointer] {
        (0..<3).flatMap { _ in
            [
                EntityPointer(ScopedReference<AlphaRecord>(spaceID: space, id: EntityID())),
                EntityPointer(ScopedReference<ZetaRecord>(spaceID: space, id: EntityID())),
            ]
        }
    }

    private func key(_ pointer: EntityPointer) -> String { pointer.stableTag + ":" + pointer.rawValue.uuidString }

    @Test("A pointer keeps the stable tag of its target type")
    func pointerKeepsTheTag() throws {
        let fixture = try CalculationFixture()
        let pointer = EntityPointer(ScopedReference<AlphaRecord>(spaceID: fixture.space, id: EntityID()))
        #expect(pointer.stableTag == "z.last")
        #expect(
            EntityPointer(ScopedReference<ZetaRecord>(spaceID: fixture.space, id: EntityID())).stableTag == "a.first")
    }

    @Test("Basis inputs and gap text order by the tag, not by the type name")
    func orderIgnoresTypeNames() throws {
        let fixture = try CalculationFixture()
        let original = try fixture.input(amount: "1")
        let references = pointers(in: fixture.space)
        let expected = references.map(key).sorted()
        #expect(expected.first?.hasPrefix("a.first:") == true)
        let inputs = try references.map { reference in
            try ResolvedCalculationInput(
                record: CalculationInputRevision(
                    reference: reference, revision: original.record.revision,
                    values: [.money(name: "amount", value: try Money("1", currency: .eur))]),
                metadata: original.metadata, readBasis: fixture.readBasis,
                details: CalculationInputDetails(dates: original.dates, disclosure: original.disclosure))
        }
        for permutation in [inputs, inputs.reversed(), inputs.shuffled()] {
            let basis = try CalculationBasis(
                query: fixture.query(selection: references), readBasis: fixture.readBasis, inputs: permutation)
            #expect(basis.inputs.map { key($0.record.reference) } == expected)
        }
        let absent = pointers(in: fixture.space)
        let basis = try CalculationBasis(
            query: fixture.query(selection: absent), readBasis: fixture.readBasis, inputs: [])
        let operands = try absent.map {
            CalculationOperand.input(try CalculationFieldKey(reference: $0, name: "amount"))
        }
        let step = try CalculationStepID("sum")
        let program = try CalculationProgram(
            formula: "gap order",
            instructions: [
                CalculationInstruction(id: step, operation: .sum(operands, unit: .money(.eur), policy: .strict))
            ], output: .step(step))
        let evaluation = try CalculationEvaluator.execute(
            program: program, basis: basis, currentReadBasis: fixture.readBasis)
        guard case .unavailable(let reason) = evaluation.result.coverage else {
            Issue.record("strict sum with gaps was not unavailable")
            return
        }
        #expect(reason == absent.map { "missing record: " + key($0) }.sorted().joined(separator: "; "))
    }

    private static var domainSources: URL {
        URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Sources/VeyrandiCore")
    }

    @Test("Each domain entity tag equals its type name, and no tag repeats")
    func tagsMatchTypeNamesAndAreUnique() throws {
        let files = try #require(
            FileManager.default.enumerator(at: Self.domainSources, includingPropertiesForKeys: nil))
        let sources = try files.compactMap { $0 as? URL }.filter { $0.pathExtension == "swift" }
            .map { try String(contentsOf: $0, encoding: .utf8) }
        let declaration = try Regex(
            #"(?:struct|enum|class)\s+([A-Za-z_]\w*)\s*(?:<[^>{]*>)?\s*:[^{]*\bDomainEntity\b[^{]*\{"#)
        let tagged = try Regex(
            #"(?:struct|enum|class)\s+([A-Za-z_]\w*)\s*(?:<[^>{]*>)?\s*:[^{]*\bDomainEntity\b[^{]*\{"#
                + #"\s*(?:public )?static let stableTag = "([^"]*)""#)
        let declared = sources.flatMap { $0.matches(of: declaration) }.count
        let pairs = sources.flatMap { source in
            source.matches(of: tagged).compactMap { match -> (String, String)? in
                guard let name = match.output[1].substring, let tag = match.output[2].substring else { return nil }
                return (String(name), String(tag))
            }
        }
        #expect(declared > 100, "the scan found only \(declared) entities")
        #expect(pairs.count == declared, "entities without a first-line tag: \(declared - pairs.count)")
        let mismatched = pairs.filter { $0.0 != $0.1 }
        #expect(mismatched.isEmpty, "tags that differ from the type name: \(mismatched)")
        #expect(Set(pairs.map(\.1)).count == pairs.count, "a tag is used twice")
    }
}
