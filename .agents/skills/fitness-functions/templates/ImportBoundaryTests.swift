// ImportBoundaryTests.swift — fitness function, Pattern 1
//
// Enforces: "only the files in `expectedImporters` may import <Framework>."
// Adapt the ALL-CAPS placeholders, drop into the existing unit-test
// target, then run the deliberate-break drill (add the import to one outside
// file → this suite MUST fail → revert).
//
// Rules baked in:
//  - Source root derived from #filePath (never a hardcoded checkout path).
//  - Anchored import-line match, so comments *about* the rule don't count.
//    The match accepts attributes and an access modifier before `import`,
//    and an optional kind keyword after it: `@preconcurrency import X`,
//    `public import X`, `internal import X`, `@testable import X`,
//    `import struct X.Y`. It rejects `import XY`.
//  - Full-set comparison — the failure names the drifted file(s).
//    Files are compared by their path relative to the source root, so two
//    files with the same name in different folders stay distinct.
//  - Companion API-surface scan: an import fence alone can't catch a file
//    reaching the underlying API directly (every file already imports
//    Foundation, which is enough to construct a URLSession).

import Foundation
import Testing

struct ImportBoundaryTests {

    // ADAPT: framework being fenced, e.g. "MusicKit", "CloudKit".
    private static let fencedModule = "FENCED_FRAMEWORK"

    // ADAPT: the fence, not a headcount. Each entry is a path relative to the
    // source root and carries the reason it is INSIDE the boundary; widening
    // this set is a documented decision made when this test fails on a file
    // that genuinely belongs inside.
    private static let expectedImporters: Set<String> = [
        "Engine/EngineFile.swift",       // the boundary owner
        "Engine/EngineCompanion.swift",  // feeds the engine; inside the fence by design
    ]

    /// Matches a trimmed line that IS the import of the fenced module.
    private static let importPattern: NSRegularExpression = {
        let module = NSRegularExpression.escapedPattern(for: fencedModule)
        let attributes = #"(?:@[A-Za-z_]+(?:\([^)]*\))?\s+)*"#
        let access = #"(?:(?:public|package|internal|fileprivate|private)\s+)?"#
        let kind = #"(?:(?:typealias|struct|class|enum|protocol|let|var|func)\s+)?"#
        let pattern = "^" + attributes + access + #"import\s+"# + kind + module + #"(?:[.\s;]|$)"#
        // The pattern is a constant; a failure here is a programming error.
        return try! NSRegularExpression(pattern: pattern)
    }()

    /// The shipped production source tree for the module under guard.
    /// For a test file at `Tests/<Module>Tests/File.swift`, the repository
    /// root is three levels above `#filePath` (file, test directory, `Tests`).
    /// A test file in a subfolder of the test directory needs one more level.
    /// ADAPT the module folder: `Sources/<Module>`.
    private var productionSourceRoot: URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent() // Tests/<Module>Tests
            .deletingLastPathComponent() // Tests
            .deletingLastPathComponent() // the repository root
            .appendingPathComponent("Sources")
            .appendingPathComponent("MODULE_NAME")
    }

    /// Paths of the Swift files under `root`, relative to `root`.
    private func swiftFiles(in root: URL) -> [String] {
        guard let enumerator = FileManager.default.enumerator(atPath: root.path) else { return [] }
        return enumerator.compactMap { $0 as? String }
            .filter { $0.hasSuffix(".swift") }
            // ADAPT: exclude non-shipping dirs (DEBUG-only spikes, generated
            // code) DELIBERATELY, with the reason: the guarantee is about
            // what ships.
            // Hidden folders and files do not ship.
            .filter { path in
                !path.split(separator: "/").contains { $0 == "Spikes" || $0.hasPrefix(".") }
            }
    }

    /// A line that IS the import (not a comment mentioning it).
    private func hasFencedImport(_ contents: String) -> Bool {
        contents
            .split(separator: "\n", omittingEmptySubsequences: false)
            .contains { line in
                let trimmed = String(line).trimmingCharacters(in: .whitespaces)
                let range = NSRange(trimmed.startIndex..., in: trimmed)
                return Self.importPattern.firstMatch(in: trimmed, range: range) != nil
            }
    }

    @Test func onlyAllowlistedFilesImportTheFencedFramework() throws {
        let root = productionSourceRoot
        let files = swiftFiles(in: root)
        #expect(!files.isEmpty, "expected the source tree at \(root.path)")

        var actualImporters: Set<String> = []
        for file in files {
            let url = root.appendingPathComponent(file)
            guard let contents = try? String(contentsOf: url, encoding: .utf8) else {
                Issue.record("could not read \(url.path)")
                continue
            }
            if hasFencedImport(contents) {
                actualImporters.insert(file)
            }
        }

        #expect(
            actualImporters == Self.expectedImporters,
            "importers drifted from the boundary contract — got \(actualImporters.sorted()), expected \(Self.expectedImporters.sorted())"
        )
    }

    /// Companion scan: the raw API surface, outside the same boundary.
    /// ADAPT the needles to the bypass routes that matter for your fence
    /// (for a network fence: URLSession construction and the shared session).
    @Test func noFileOutsideTheBoundaryUsesTheRawAPIDirectly() throws {
        let root = productionSourceRoot
        let files = swiftFiles(in: root)
        #expect(!files.isEmpty, "expected the source tree at \(root.path)")

        let bypassNeedles = ["URLSession(", "URLSession.shared"]

        for file in files where !Self.expectedImporters.contains(file) {
            let url = root.appendingPathComponent(file)
            guard let contents = try? String(contentsOf: url, encoding: .utf8) else {
                Issue.record("could not read \(url.path)")
                continue
            }
            for needle in bypassNeedles {
                #expect(
                    !contents.contains(needle),
                    "\(file) uses \(needle) outside the boundary — the fence covers the API, not just the import"
                )
            }
        }
    }
}
