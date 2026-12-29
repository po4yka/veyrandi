#if canImport(UIKit)
    import Testing
    import UIKit
    import VeyrandiApplication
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

        @Test("Every row icon loads", arguments: SettingsIcon.allCases)
        func rowIconLoads(icon: SettingsIcon) {
            let image = UIImage(named: icon.rawValue, in: .presentation, with: nil)
            #expect(image?.isSymbolImage == true, "No symbol \(icon.rawValue)")
        }

        @Test("Every release note has a row icon", arguments: NativeReleaseNotes.catalog.values.flatMap { $0 })
        func releaseNoteHasRowIcon(note: NativeReleaseNote) {
            #expect(SettingsIcon(rawValue: note.symbol) != nil, "No row icon \(note.symbol)")
        }

        @Test("Each data-path glyph loads", arguments: [NativeDataPath.device, .cloud])
        func dataPathSymbolLoads(path: NativeDataPath) {
            #expect(UIImage(systemName: path.symbol) != nil, "No symbol \(path.symbol)")
        }
    }
#endif
