import Foundation
import Testing

@Suite("Readers of the life-time unit")
struct LifeTimeUnitReadersTests {
    private static let allowed: Set<String> = [
        "App/NativeDisplayUnitPreference.swift",
        "Sources/VeyrandiUI/Calendar/NativeCalendarGrid.swift",
        "Sources/VeyrandiUI/Chrome/NativeUnitSwitch.swift",
        "Sources/VeyrandiUI/Chrome/RootChrome.swift",
        "Sources/VeyrandiUI/Navigation/ShellState.swift",
        "Sources/VeyrandiUI/Preferences/NativeLifeTimeRatePage.swift",
        "Sources/VeyrandiUI/Preferences/NativePersonalFactsHub.swift",
        "Sources/VeyrandiUI/Records/NativeTransactionDayHeader.swift",
        "Sources/VeyrandiUI/Shell/AppShell.swift",
        "Sources/VeyrandiUI/Shell/LumenUnitPhase.swift",
        "Sources/VeyrandiUI/Threads/NativePromisedTimePage.swift",
        "Sources/VeyrandiUI/Figures/FigureRenderer.swift",
    ]
    private static let gate: Set<String> = [
        "Sources/VeyrandiUI/Figures/FigureBasis.swift", "Sources/VeyrandiUI/Figures/FigureRenderer.swift",
    ]
    private static let basisModels: Set<String> = [
        "Sources/VeyrandiUI/CashFlow/NativeOverviewReadoutTime.swift",
        "Sources/VeyrandiUI/ReportSummary/NativeAnalyticsHours.swift",
        "Sources/VeyrandiUI/Story/NativeMonthStoryBody.swift",
    ]
    private static let shownTime: Set<String> = [
        "Sources/VeyrandiApplication/SystemSurfaces/SystemSurfaceLifeTime.swift"
    ]
    private static let modelLoaders: Set<String> = [
        "Sources/VeyrandiUI/Calendar/NativeCalendarPage.swift",
        "Sources/VeyrandiUI/Destinations/TransactionsRoot.swift",
        "Sources/VeyrandiUI/OverviewContent/NativeOverviewTripLinkPicker.swift",
        "Sources/VeyrandiUI/Planning/NativeBudgetBarLoading.swift",
    ]
    private static let models: Set<String> = [
        "NativeAnalyticsHours", "NativeBudgetTime", "NativeCapTime", "NativeLifeTimeFlow", "NativeMonthStoryHours",
        "NativeOverviewReadoutTime", "NativeOwnedItemTime",
    ]
    private static let widgetGap = "Widgets/LifeTimeWidget.swift"
    private static let basisHolders: Set<String> = [
        "App/NativeAppView.swift",
        "Sources/VeyrandiUI/Calendar/NativePlannedCalendarData.swift",
        "Sources/VeyrandiUI/Destinations/TransactionsRoot.swift",
        "Sources/VeyrandiUI/OverviewContent/NativeOverviewTripLinkPicker.swift",
        "Sources/VeyrandiUI/Planning/NativeBudgetBarLoading.swift",
        "Sources/VeyrandiUI/Privacy/AmountsHidden.swift",
        "Sources/VeyrandiUI/Shell/AppShell.swift",
        "Sources/VeyrandiUI/Threads/NativePromisedTimePage.swift",
    ]
    private static let calendarDays = "Widgets/BudgetAccessories.swift"
    private static let workHours: Set<String> = [
        "Sources/VeyrandiUI/Analysis/NativeConversationEvidence.swift",
        "Sources/VeyrandiUI/LifeTools/NativeJobPage.swift",
        "Sources/VeyrandiUI/LifeTools/ToolMarks/NativeJobToolRow.swift",
    ]

    @Test("Only the renderer and the listed files read the unit or the earning basis")
    func onlyAllowedFilesReadTheUnit() throws {
        let sources = try Self.sources()
        let readers = Self.readers(in: sources)
        #expect(
            readers.subtracting(Self.allowed).isEmpty,
            "Show a figure through FigureRenderer instead: \(readers.subtracting(Self.allowed).sorted())")
        #expect(
            Self.allowed.subtracting(readers).isEmpty,
            "Remove the files that no longer read the unit: \(Self.allowed.subtracting(readers).sorted())")
    }

    @Test("Only the renderer makes and formats the time that a view shows or speaks")
    func onlyTheRendererFormatsTime() throws {
        let sources = try Self.sources()
        let bypasses = Self.bypasses(in: sources)
        #expect(
            !bypasses.contains { $0.0 != Self.widgetGap },
            "Get shown and spoken time from FigureRenderer instead: \(bypasses)")
        #expect(
            bypasses.contains { $0.0 == Self.widgetGap },
            "The widget no longer formats its own time: remove the widget gap from this test")
    }

    @Test("Only the listed models carry hours out of the renderer")
    func onlyListedModelsLeaveTheRenderer() throws {
        let models = Self.models(in: try Self.sources())
        #expect(models == Self.models, "A view gets only rendered time or a listed model: \(models.sorted())")
    }

    @Test("The bypass scan finds each planted call")
    func scanFindsPlantedBypasses() {
        let sources = [
            "Sources/VeyrandiUI/A.swift": "let value: NativeLifeTimeValue? = nil",
            "Sources/VeyrandiUI/B.swift": "let figures = FigureRenderer(selected: true, lifeTime: nil)",
            "Sources/VeyrandiUI/C.swift": "Text(localizer(\"\\(count) hours of your life\"))",
            "Sources/VeyrandiUI/D.swift": "guard NativeLifeTime.follows(time, money) != nil",
            "Sources/VeyrandiApplication/E.swift": "let shown = NativeLifeTimeValue.shown(hours)",
            "Sources/VeyrandiUI/F.swift": "Text(\"\\(figures.hours(price, on: day) ?? .zero) h\")",
            "Sources/VeyrandiUI/G.swift": "let basis = figures.modelBasis",
            "Sources/VeyrandiUI/H.swift": "let time = rate.shownTime(for: price)",
            "App/I.swift": "Text(\"\\(value) min\")",
            "Widgets/J.swift": "Text(verbatim: \"\\(number) min\")",
            "Sources/VeyrandiUI/LifeTools/NativeJobPage.swift": "Text.shell(\"\\(hours) h\")",
            "Sources/VeyrandiUI/Figures/FigureRenderer.swift": "let value: NativeLifeTimeValue? = nil",
            "Sources/VeyrandiApplication/Life/NativeLifeTime.swift": "NativeLifeTimeValue.shown(hours)",
            "Sources/VeyrandiUI/Calendar/NativeCalendarPage.swift": "lifeTime: figures.modelBasis",
            "Sources/VeyrandiUI/Clean.swift": "Text(verbatim: figures.text(entry)?.shown ?? money)",
            "Sources/VeyrandiUI/Days.swift": "Text.shell(\"\\(days) days left\")",
        ]
        #expect(
            Self.bypasses(in: sources).map(\.0) == [
                "App/I.swift", "Sources/VeyrandiApplication/E.swift", "Sources/VeyrandiUI/A.swift",
                "Sources/VeyrandiUI/B.swift", "Sources/VeyrandiUI/C.swift", "Sources/VeyrandiUI/D.swift",
                "Sources/VeyrandiUI/F.swift", "Sources/VeyrandiUI/F.swift", "Sources/VeyrandiUI/G.swift",
                "Sources/VeyrandiUI/H.swift", "Widgets/J.swift",
            ])
    }

    @Test("The bypass scan finds each leak that a review planted")
    func scanFindsReviewLeaks() {
        let sources = [
            "Sources/VeyrandiUI/A.swift": "var leaked: FigureBasis?\n_ = figures.block { leaked = $0; return nil }",
            "Sources/VeyrandiUI/B.swift": "var leaked: Any?\n_ = figures.block { leaked = $0; return nil }",
            "Sources/VeyrandiUI/C.swift":
                "_ = figures.measure({ basis in\n    shown = basis.budget(pace, today: day)\n})",
            "Sources/VeyrandiUI/D.swift": "let figures = FigureRenderer.init(selected: true, lifeTime: nil)",
            "Sources/VeyrandiUI/E.swift": "let renderer: FigureRenderer = .init(selected: true, lifeTime: nil)",
            "Sources/VeyrandiUI/F.swift": "Text(verbatim: \"\\(x) d\")",
            "Sources/VeyrandiUI/G.swift": "Text(\"\\(h)\\u{00A0}h\")",
            "Sources/VeyrandiUI/H.swift": "Text(localizer(\"\\(count) hours\"))",
            "Sources/VeyrandiUI/I.swift": "let label = number + \" h\"",
            "Sources/VeyrandiUI/J.swift": "let time: NativeLifeTime? = nil",
            "Sources/VeyrandiUI/Clean.swift":
                "let times = figures.block { basis in\n    let hours = basis.flow(parts)\n    return nil\n}",
            "Sources/VeyrandiUI/Statics.swift": "let gap = NativeLifeTime.difference(left, right)",
        ]
        #expect(
            Self.bypasses(in: sources).map(\.0) == [
                "Sources/VeyrandiUI/A.swift", "Sources/VeyrandiUI/A.swift", "Sources/VeyrandiUI/B.swift",
                "Sources/VeyrandiUI/C.swift", "Sources/VeyrandiUI/D.swift", "Sources/VeyrandiUI/E.swift",
                "Sources/VeyrandiUI/F.swift", "Sources/VeyrandiUI/G.swift", "Sources/VeyrandiUI/H.swift",
                "Sources/VeyrandiUI/I.swift", "Sources/VeyrandiUI/J.swift",
            ])
    }

    @Test("The model scan finds a planted conformance")
    func scanFindsPlantedModels() {
        let sources = [
            "Sources/VeyrandiUI/A.swift": "extension ExactRational: FigureModel {}",
            "Sources/VeyrandiUI/B.swift": "struct NativeAnalyticsHours: Hashable, FigureModel {",
            "Sources/VeyrandiUI/C.swift": "protocol FigureModel {}",
            "Sources/VeyrandiUI/D.swift": "extension NativeLifeTime:\n    FigureModel {}",
            "Sources/VeyrandiUI/E.swift": "typealias Leak = FigureModel",
        ]
        #expect(Self.models(in: sources) == ["ExactRational", "Leak", "NativeAnalyticsHours", "NativeLifeTime"])
    }

    @Test("The scan finds a planted read and ignores the declarations")
    func scanFindsAPlantedRead() {
        let sources = [
            "Sources/VeyrandiUI/Planted.swift": "@Environment(\\.lifeTimeUnit) private var unit",
            "Sources/VeyrandiUI/Basis.swift": "@Environment(\\.nativeLifeTime) private var time",
            "Sources/VeyrandiUI/Path.swift": "@Environment(\\EnvironmentValues.nativeLifeTime) private var time",
            "Sources/VeyrandiUI/Whole.swift":
                "@Environment(\\.self) private var values\nlet time = values.nativeLifeTime",
            "Sources/VeyrandiUI/Privacy/AmountsHidden.swift": "@Entry public var lifeTimeUnit: Bool = false",
        ]
        #expect(
            Self.readers(in: sources) == [
                "Sources/VeyrandiUI/Planted.swift", "Sources/VeyrandiUI/Basis.swift", "Sources/VeyrandiUI/Path.swift",
                "Sources/VeyrandiUI/Whole.swift",
            ])
    }

    private static func sources() throws -> [String: String] {
        let root = URL(filePath: #filePath).deletingLastPathComponent().appending(path: "../..").standardized
        try #require(FileManager.default.fileExists(atPath: root.appending(path: "Package.swift").path))
        var sources: [String: String] = [:]
        for folder in ["Sources", "App", "Widgets"] {
            let directory = root.appending(path: folder)
            let entries = try #require(FileManager.default.enumerator(at: directory, includingPropertiesForKeys: nil))
            for case let file as URL in entries where file.pathExtension == "swift" {
                let relative = String(file.standardized.path.dropFirst(root.path.count + 1))
                sources[relative] = try String(contentsOf: file, encoding: .utf8)
            }
        }
        try #require(sources.keys.contains { $0.hasPrefix("App/") })
        try #require(sources.keys.contains { $0.hasPrefix("Widgets/") })
        try #require(sources.count > 100)
        return sources
    }

    private static func bypasses(in sources: [String: String]) -> [(String, String)] {
        let view: [(String, Regex<Substring>)] = [
            ("time value", /\bNativeLifeTimeValue\b/),
            ("renderer made outside the environment", /\bFigureRenderer\s*(?:\.init\s*)?\(/),
            ("renderer made by inference", /:\s*FigureRenderer\??\s*=\s*\.init\b/),
            ("unit added to a number", /\+\s*"(?:\s|\\u\{00A0\}|\u{00A0})(?:h|min|d)"/),
            ("of your life text", /(?:minutes|hours|days) of your life/),
            ("block check", /NativeLifeTime\.follows\b/),
            ("raw hours from the renderer", /\b\w*[fF]igures\.hours\(/),
            ("time at a rate", /\.shownTime\(for:/),
        ]
        let unit = /\\\([^\n]*\)(?:\s|\\u\{00A0\}|\u{00A0})?(?:h|min|d|hours|minutes)"/
        var found: [(String, String)] = []
        for (path, source) in sources.sorted(by: { $0.key < $1.key }) {
            if path.hasPrefix("Sources/VeyrandiUI/") || path.hasPrefix("App/") || path.hasPrefix("Widgets/") {
                guard !gate.contains(path) else { continue }
                found += view.filter { source.contains($0.1) }.map { (path, $0.0) }
                if source.contains(/\bFigureBasis\b/), !basisModels.contains(path) {
                    found.append((path, "earning basis named outside the gate"))
                }
                if source.contains(/\bNativeLifeTime\b(?!\.)/), !basisHolders.contains(path) {
                    found.append((path, "earning basis held outside the gate"))
                }
                if figureClosures(in: source).contains(where: { $0.contains(captured) }) {
                    found.append((path, "value carried out of a figure closure"))
                }
                if source.contains(unit), !workHours.contains(path), path != calendarDays {
                    found.append((path, "time unit made by hand"))
                }
                if source.contains(/\.modelBasis\b/), !modelLoaders.contains(path) {
                    found.append((path, "earning basis outside a model loader"))
                }
            } else if path.hasPrefix("Sources/VeyrandiApplication/"),
                !path.hasPrefix("Sources/VeyrandiApplication/Life/"),
                source.contains(/NativeLifeTimeValue\.shown\(/)
            {
                if !shownTime.contains(path) || !source.contains("NativeLifeTime.follows") {
                    found.append((path, "shown time with no block check"))
                }
            }
        }
        return found
    }

    private static var captured: Regex<Substring> {
        /(?:^|\n|;|\{)\s*[a-z_][\w.]*(?:\[[^\]\n]*\])?\s*(?:=|\+=|-=)\s|\.append\(/
    }

    private static func figureClosures(in source: String) -> [Substring] {
        source.ranges(of: /\.(?:block|lifeBlock|measure|measureLife|ranked)\b[^{\n]*\{/).compactMap { call in
            let open = source.index(before: call.upperBound)
            var depth = 0
            var index = open
            while index < source.endIndex {
                if source[index] == "{" { depth += 1 } else if source[index] == "}" { depth -= 1 }
                if depth == 0 { return source[source.index(after: open)..<index] }
                index = source.index(after: index)
            }
            return nil
        }
    }

    private static func models(in sources: [String: String]) -> Set<String> {
        let pattern =
            /(?:struct|extension|class|enum)\s+(\w+)\b[^{]*?\bFigureModel\b|typealias\s+(\w+)\s*=\s*FigureModel\b/
        return Set(
            sources.values.flatMap {
                $0.matches(of: pattern).compactMap { ($0.output.1 ?? $0.output.2).map(String.init) }
            })
    }

    private static func readers(in sources: [String: String]) -> Set<String> {
        let pattern = /\.(lifeTimeUnit|nativeLifeTime)\b/
        return Set(sources.filter { $0.value.contains(pattern) }.keys)
    }
}
