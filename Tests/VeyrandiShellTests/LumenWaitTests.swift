#if os(iOS)
    import SwiftUI
    import Testing
    import UIKit

    @testable import VeyrandiUI

    @MainActor struct LumenWaitTests {
        @Test(arguments: [DynamicTypeSize.large, .accessibility3])
        func aButtonKeepsItsSizeWhileItsActionRuns(textSize: DynamicTypeSize) {
            let idle = size(working: false, textSize: textSize)
            #expect(idle.height > 0)
            #expect(size(working: true, textSize: textSize) == idle)
        }

        @Test(arguments: [false, true]) func aCapsuleIsAsWideAsItsTextWithOrWithoutAWait(working: Bool) {
            let plain = capsule(Text(verbatim: "Upload now"))
            #expect(plain.width > 44 && plain.width < 200)
            #expect(capsule(Text(verbatim: "Upload now").lumenWorking(working)) == plain)
        }

        @Test func aWaitStaysHiddenUntilTheHoldEnds() async {
            let clock = ContinuousClock()
            let start = clock.now
            #expect(await LumenHeroMotion.held())
            #expect(clock.now - start >= LumenHeroMotion.hold)
        }

        @Test func aCancelledHoldShowsNothing() async {
            let hold = Task { await LumenHeroMotion.held() }
            hold.cancel()
            #expect(await hold.value == false)
        }

        private func capsule(_ label: some View) -> CGSize {
            UIHostingController(
                rootView: Button {
                } label: {
                    label
                }.buttonStyle(.actionCapsule)
            )
            .sizeThatFits(in: CGSize(width: 320, height: 600))
        }

        private func size(working: Bool, textSize: DynamicTypeSize) -> CGSize {
            UIHostingController(
                rootView: Text(verbatim: "Upload now").lumenWorking(working).dynamicTypeSize(textSize)
            )
            .sizeThatFits(in: CGSize(width: 320, height: 600))
        }
    }
#endif
