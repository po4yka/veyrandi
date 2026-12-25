import SwiftUI
import Testing
import UIKit

@testable import VeyrandiUI

@MainActor
struct SetupFlowUpdateTests {
    @MainActor
    private final class Seen {
        var pages: [Int: SetupPage] = [:]
        var draws = 0
    }

    private struct Reader: View {
        let index: Int
        let seen: Seen
        @Environment(SetupFlow.self) private var flow

        var body: some View {
            Color.clear.opacity(readsWork(drawing: flow.page) && flow.isWorking ? 0.5 : 1)
        }

        private func readsWork(drawing page: SetupPage) -> Bool {
            seen.pages[index] = page
            seen.draws += 1
            return index.isMultiple(of: 2)
        }
    }

    @Test func aPageChangeDrawsNothingBeforeItEnds() throws {
        let flow = SetupFlow(route: SetupRoute(personal: true), now: .now)
        let seen = Seen()
        let scene = try #require(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        window.rootViewController = UIHostingController(
            rootView: ZStack { ForEach(0..<8, id: \.self) { Reader(index: $0, seen: seen) } }.environment(flow))
        window.isHidden = false
        defer { window.isHidden = true }
        window.layoutIfNeeded()
        #expect(seen.pages.count == 8)
        for page in SetupPage.allCases.dropFirst() {
            let draws = seen.draws
            flow.isWorking.toggle()
            flow.go(to: page)
            #expect(seen.draws == draws)
            window.layoutIfNeeded()
            #expect(seen.pages.values.allSatisfy { $0 == page })
        }
    }
}
