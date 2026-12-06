import Foundation
import Testing

@Suite("Readers of the life-time unit")
struct LifeTimeUnitReadersTests {
    private static let allowed: Set<String> = [
        "Sources/VeyrandiUI/Chrome/NativeUnitSwitch.swift",
        "Sources/VeyrandiUI/Chrome/RootChrome.swift",
        "Sources/VeyrandiUI/Converter/NativeConverterSheet.swift",
        "Sources/VeyrandiUI/DesignSystem/LumenUnitRing.swift",
        "Sources/VeyrandiUI/Destinations/TransactionsRoot.swift",
        "Sources/VeyrandiUI/Preferences/NativeLifeTimeRatePage.swift",
        "Sources/VeyrandiUI/Shell/AppShell.swift",
        "Sources/VeyrandiUI/Story/NativeMonthStoryBody.swift",
        "Sources/VeyrandiUI/SummaryCard/FigureRenderer.swift",
    ]

    @Test("Only the renderer and the listed files read the unit or the earning basis")
    func onlyAllowedFilesReadTheUnit() throws {
        let root = URL(filePath: #filePath).deletingLastPathComponent().appending(path: "../..").standardized
        try #require(FileManager.default.fileExists(atPath: root.appending(path: "Package.swift").path))
        var sources: [String: String] = [:]
        for folder in ["Sources", "App"] {
            let directory = root.appending(path: folder)
            let entries = try #require(FileManager.default.enumerator(at: directory, includingPropertiesForKeys: nil))
            for case let file as URL in entries where file.pathExtension == "swift" {
                let relative = String(file.standardized.path.dropFirst(root.path.count + 1))
                sources[relative] = try String(contentsOf: file, encoding: .utf8)
            }
        }
        try #require(sources.count > 100)
        let readers = Self.readers(in: sources)
        #expect(
            readers.subtracting(Self.allowed).isEmpty,
            "Show a figure through FigureRenderer instead: \(readers.subtracting(Self.allowed).sorted())")
        #expect(
            Self.allowed.subtracting(readers).isEmpty,
            "Remove the files that no longer read the unit: \(Self.allowed.subtracting(readers).sorted())")
    }

    @Test("Only the renderer checks whether a time figure follows its money")
    func onlyTheRendererGatesTime() throws {
        let root = URL(filePath: #filePath).deletingLastPathComponent().appending(path: "../..").standardized
        let directory = root.appending(path: "Sources/VeyrandiUI")
        let entries = try #require(FileManager.default.enumerator(at: directory, includingPropertiesForKeys: nil))
        var checks: [String] = []
        for case let file as URL in entries where file.pathExtension == "swift" {
            let source = try String(contentsOf: file, encoding: .utf8)
            if source.contains("NativeLifeTime.follows") { checks.append(file.lastPathComponent) }
        }
        #expect(checks == ["FigureRenderer.swift"], "Pass the money of each time figure to FigureRenderer instead")
    }

    @Test("The scan finds a planted read and ignores the declarations")
    func scanFindsAPlantedRead() {
        let sources = [
            "Sources/VeyrandiUI/Planted.swift": "@Environment(\\.lifeTimeUnit) private var unit",
            "Sources/VeyrandiUI/Basis.swift": "@Environment(\\.nativeLifeTime) private var time",
            "Sources/VeyrandiUI/Privacy/AmountsHidden.swift": "@Entry public var lifeTimeUnit: Bool = false",
        ]
        #expect(Self.readers(in: sources) == ["Sources/VeyrandiUI/Planted.swift", "Sources/VeyrandiUI/Basis.swift"])
    }

    private static func readers(in sources: [String: String]) -> Set<String> {
        let pattern = /\\\.(lifeTimeUnit|nativeLifeTime)\b/
        return Set(sources.filter { $0.value.contains(pattern) }.keys)
    }
}
