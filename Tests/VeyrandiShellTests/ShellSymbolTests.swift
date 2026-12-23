#if canImport(UIKit)
    import Testing
    import UIKit
    import VeyrandiPresentation

    @testable import VeyrandiUI

    @Suite("Shell symbols load")
    struct ShellSymbolTests {
        @Test("Every destination symbol loads", arguments: RootDestination.allCases)
        func destinationSymbolLoads(destination: RootDestination) {
            let image = UIImage(named: destination.symbolName, in: .presentation, with: nil)
            #expect(image?.isSymbolImage == true, "No symbol \(destination.symbolName)")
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
