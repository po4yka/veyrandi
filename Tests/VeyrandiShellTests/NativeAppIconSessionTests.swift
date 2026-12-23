import Foundation
import Testing
import VeyrandiUI

@MainActor
struct NativeAppIconSessionTests {
    @Test func startShowsTheIconOfTheSystem() {
        #expect(NativeAppIconSession(system: AppIconTestSystem()).icon == .coinBars)
        #expect(NativeAppIconSession(system: AppIconTestSystem(name: "VeyrandiCoin")).icon == .dollarSign)
        #expect(NativeAppIconSession(system: AppIconTestSystem(name: "VeyrandiCoinPlain")).icon == .noSign)
        #expect(NativeAppIconSession(system: AppIconTestSystem(name: "VeyrandiSpindle")).icon == .spindle)
        #expect(NativeAppIconSession(system: AppIconTestSystem(name: "Unknown")).icon == nil)
    }

    @Test func eachIconHasItsPreviewImageSet() {
        #expect(NativeAppIcon.spindle.previewName == "AppIconSpindle")
        let catalog = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appending(path: "Sources/VeyrandiUI/Resources/AppIcons.xcassets")
        for icon in NativeAppIcon.allCases {
            let contents = catalog.appending(path: "\(icon.previewName).imageset/Contents.json")
            #expect(FileManager.default.fileExists(atPath: contents.path), "\(icon.previewName)")
        }
    }

    @Test func selectionChangesTheIconOfTheSystem() async {
        let system = AppIconTestSystem()
        let session = NativeAppIconSession(system: system)
        await session.select(.noSign)
        #expect(system.alternateIconName == "VeyrandiCoinPlain")
        #expect(session.icon == .noSign)
        await session.select(.spindle)
        #expect(system.alternateIconName == "VeyrandiSpindle")
        #expect(session.icon == .spindle)
        await session.select(.dollarSign)
        #expect(system.alternateIconName == "VeyrandiCoin")
        #expect(session.icon == .dollarSign)
        await session.select(.coinBars)
        #expect(system.alternateIconName == nil)
        #expect(session.icon == .coinBars)
        #expect(system.requests == ["VeyrandiCoinPlain", "VeyrandiSpindle", "VeyrandiCoin", nil])
        #expect(!session.failed)
        #expect(!session.isChanging)
    }

    @Test func currentIconNeedsNoRequest() async {
        let system = AppIconTestSystem(name: "VeyrandiCoinPlain")
        let session = NativeAppIconSession(system: system)
        await session.select(.noSign)
        #expect(system.requests.isEmpty)
    }

    @Test func unknownIconOfTheSystemGivesWayToASelection() async {
        let system = AppIconTestSystem(name: "Unknown")
        let session = NativeAppIconSession(system: system)
        await session.select(.coinBars)
        #expect(system.requests == [nil])
        #expect(session.icon == .coinBars)
    }

    @Test func refusedChangeKeepsTheIconOfTheSystem() async {
        let system = AppIconTestSystem()
        let session = NativeAppIconSession(system: system)
        system.refuses = true
        await session.select(.noSign)
        #expect(session.icon == .coinBars)
        #expect(session.failed)
        await session.select(.coinBars)
        #expect(!session.failed)
        #expect(system.requests == ["VeyrandiCoinPlain"])
        system.refuses = false
        await session.select(.noSign)
        #expect(session.icon == .noSign)
        #expect(!session.failed)
    }
}

@MainActor
private final class AppIconTestSystem: NativeAppIconSystem {
    private(set) var alternateIconName: String?
    private(set) var requests: [String?] = []
    var refuses = false

    init(name: String? = nil) { alternateIconName = name }

    func setAlternateIconName(_ alternateIconName: String?) async throws {
        requests.append(alternateIconName)
        if refuses { throw CancellationError() }
        self.alternateIconName = alternateIconName
    }
}
