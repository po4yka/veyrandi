#if canImport(UIKit)
    import Testing
    import UIKit

    @testable import VeyrandiUI

    /// Runs in the iOS unit lane. On the iOS 26.5 Simulator it guards against symbols newer than iOS 26.5: such a
    /// symbol loads as nil there. It cannot catch a symbol added in iOS 26.1 to 26.5, because that symbol loads on the
    /// 26.5 runtime. The shell symbols date from iOS 13 and 14 (`name_availability.plist` of CoreGlyphs, recorded in
    /// `design.md`), so each exists on the app floor of iOS 26.0.
    @Suite("Shell symbols load as system images")
    struct ShellSymbolTests {
        @Test("Every destination symbol loads", arguments: RootDestination.allCases)
        func destinationSymbolLoads(destination: RootDestination) {
            #expect(UIImage(systemName: destination.symbolName) != nil, "No symbol \(destination.symbolName)")
        }

        @Test(
            "Every command symbol loads in both Hide amounts states",
            arguments: [ContextCommand.amounts, .search],
            [false, true]
        )
        func commandSymbolLoads(command: ContextCommand, amountsHidden: Bool) {
            guard case .symbol(let name) = command.mark(amountsHidden: amountsHidden) else {
                Issue.record("No symbol for \(command)"); return
            }
            #expect(UIImage(systemName: name) != nil, "No symbol \(name)")
        }

        @Test("Each data-path glyph loads", arguments: [NativeDataPath.device, .cloud])
        func dataPathSymbolLoads(path: NativeDataPath) {
            #expect(UIImage(systemName: path.symbol) != nil, "No symbol \(path.symbol)")
        }
    }
#endif
