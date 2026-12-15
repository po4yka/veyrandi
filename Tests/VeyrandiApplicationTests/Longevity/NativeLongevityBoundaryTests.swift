import Foundation
import Synchronization
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiIntegrations
import VeyrandiPersistence

@Suite(.serialized)
struct NativeLongevityBoundaryTests {
    static let markers = ["birthYear", "medianYears", "lowYears", "highYears", "overviewOffered", "showsCount"]

    private func savedProfile(at store: NativeLongevityStore) throws -> String {
        var model = NativeLongevityModel(store: store, tables: try NativeLongevityFixture.tables())
        let utc = try #require(DomainTimeZone.zone(for: "UTC"))
        let now = NativeLongevityFixture.instant(2026, 7, 1, zone: utc)
        #expect(
            model.save(LongevityProfile(country: "AA", birthYear: 1990, choice: .combined), now: now, zone: utc) == nil)
        let stored = try String(contentsOf: store.url, encoding: .utf8)
        for marker in Self.markers { #expect(stored.contains(marker)) }
        return stored
    }

    @Test func failureLogCarriesNoProfileValue() throws {
        let captured = Mutex<[String]>([])
        NativeFailureLog.install { stage, domain, code in captured.withLock { $0.append("\(stage) \(domain) \(code)") }
        }
        defer { NativeFailureLog.install { _, _, _ in } }
        let store = NativeLongevityFixture.store()
        let stored = try savedProfile(at: store)
        try Data((stored + "damaged").utf8).write(to: store.url)
        let damaged = NativeLongevityModel(store: store, tables: try NativeLongevityFixture.tables())
        #expect(damaged.profile == nil)
        let blocked = FileManager.default.temporaryDirectory.appending(path: "longevity-\(UUID().uuidString)")
        try Data().write(to: blocked)
        var failing = NativeLongevityModel(
            store: NativeLongevityStore(
                url: blocked.appending(path: "profile.json"), documents: NativeProtectedDocuments(),
                decode: NativeEurostatMortality.release),
            tables: try NativeLongevityFixture.tables())
        let utc = try #require(DomainTimeZone.zone(for: "UTC"))
        _ = failing.save(
            LongevityProfile(country: "AA", birthYear: 1990, choice: .combined),
            now: NativeLongevityFixture.instant(2026, 7, 1, zone: utc), zone: utc)
        #expect(failing.saveFailed)
        let lines = captured.withLock { $0 }
        #expect(lines.contains { $0.hasPrefix("life-time profile load ") })
        #expect(lines.contains { $0.hasPrefix("life-time profile save ") })
        for line in lines where line.hasPrefix("life-time profile") {
            for marker in Self.markers + ["1990", "AA", "14610", "combined"] { #expect(!line.contains(marker)) }
        }
    }

    @Test func diagnosticsStoreKeepsOnlyItsPayloadWithAProfilePresent() throws {
        let root = FileManager.default.temporaryDirectory.appending(path: "longevity-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: root) }
        let profile = NativeLongevityStore(
            url: root.appending(path: "Longevity").appending(path: "profile.json"),
            documents: NativeProtectedDocuments(), decode: NativeEurostatMortality.release)
        _ = try savedProfile(at: profile)
        let diagnostics = NativeDiagnosticsStore(directory: root.appending(path: "Diagnostics"))
        try diagnostics.setEnabled(true)
        try diagnostics.receive(Data("{\"crashDiagnostics\":[]}".utf8), at: Date(timeIntervalSince1970: 1))
        let reports = diagnostics.reports()
        #expect(reports.count == 1)
        for report in reports {
            let text = try String(contentsOf: report.url, encoding: .utf8)
            for marker in Self.markers { #expect(!text.contains(marker)) }
        }
        let standard = try #require(
            NativeLongevityStore.standard(
                documents: NativeProtectedDocuments(), decode: NativeEurostatMortality.release))
        #expect(standard.url.pathComponents.contains("Longevity"))
        #expect(!standard.url.pathComponents.contains("Diagnostics"))
    }

    @Test(arguments: [
        "Sources/VeyrandiPersistence", "Sources/VeyrandiIntegrations", "Sources/VeyrandiCLI",
        "Sources/VeyrandiApplication/Sync", "Sources/VeyrandiApplication/Data", "Sources/VeyrandiApplication/Analysis",
        "Sources/VeyrandiApplication/AI", "Sources/VeyrandiApplication/Diagnostics",
        "Sources/VeyrandiApplication/Privacy", "Sources/VeyrandiApplication/Automation",
        "Sources/VeyrandiUI/Analysis", "Sources/VeyrandiUI/Data", "Sources/VeyrandiUI/Sync", "Share", "Widgets", "Mac",
        "App/SystemSurfaces",
    ])
    func codeThatSendsOrPublishesDataNeverNamesTheProfile(folder: String) throws {
        let root = URL(filePath: #filePath).deletingLastPathComponent().appending(path: "../../..").standardized
        try #require(FileManager.default.fileExists(atPath: root.appending(path: "project.yml").path))
        let directory = root.appending(path: folder)
        let entries = try #require(FileManager.default.enumerator(at: directory, includingPropertiesForKeys: nil))
        let files = entries.compactMap { $0 as? URL }.filter { $0.pathExtension == "swift" }
        try #require(!files.isEmpty, "The folder \(folder) must contain Swift sources.")
        var offenders: [String] = []
        for file in files {
            let source = try String(contentsOf: file, encoding: .utf8)
            if source.contains("Longevity") || source.contains("LifeTable") || source.contains("LifeTimeShare") {
                offenders.append(String(file.path.dropFirst(root.path.count + 1)))
            }
        }
        #expect(offenders.isEmpty, "The life-time profile stays on the device: \(offenders.sorted())")
    }

    @Test func macProfileIsOnlyAvailableToItsLocalViews() throws {
        let root = URL(filePath: #filePath).deletingLastPathComponent().appending(path: "../../..").standardized
        let composition = try String(
            contentsOf: root.appending(path: "App/NativeMacLifeTimeComposition.swift"), encoding: .utf8)
        let ledger = try String(contentsOf: root.appending(path: "Mac/MacLedger.swift"), encoding: .utf8)
        #expect(composition.contains("fileprivate private(set) var session: NativeLongevitySession?"))
        #expect(!ledger.contains("MacTimeDisplay"))
        for sink in [
            "MacLedger", "SystemSurface", "NativeAnalysis", "WidgetCenter", "NativeSync", "URLSession",
            "NativeFailureLog",
        ] {
            #expect(!composition.contains(sink))
        }
    }
}
