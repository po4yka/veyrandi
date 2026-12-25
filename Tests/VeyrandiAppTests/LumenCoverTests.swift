import Observation
import SwiftUI
import Testing
import UIKit

@testable import VeyrandiUI

@MainActor
@Suite("Cover of a page", .serialized, .timeLimit(.minutes(1)))
struct LumenCoverTests {
    @Test("A sheet and a full-screen cover stop the light of the page until they close", arguments: [false, true])
    func presentation(fullScreen: Bool) async throws {
        let model = CoverModel(fullScreen: fullScreen)
        let scene = try #require(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        let host = UIHostingController(rootView: CoveredShell(model: model))
        window.rootViewController = host
        window.isHidden = false
        defer { window.isHidden = true }
        window.layoutIfNeeded()
        await until { model.cover != nil }
        let cover = try #require(model.cover)
        #expect(!cover.isCovered)
        model.presents = true
        await until { cover.isCovered && model.opened }
        #expect(cover.isCovered)
        #expect(cover.isDimmed != fullScreen)
        #expect(host.view.window != nil)
        model.presents = false
        await until { !cover.isCovered }
        #expect(!cover.isCovered)
    }
}

@MainActor @Observable
private final class CoverModel {
    let fullScreen: Bool
    var presents = false
    var opened = false
    var cover: LumenCover?

    init(fullScreen: Bool) { self.fullScreen = fullScreen }
}

private struct CoveredShell: View {
    let model: CoverModel

    var body: some View {
        CoveredPage(model: model).lumenPage()
            .lumenPageHidden(model.presents && model.fullScreen)
            .sheet(isPresented: presents(fullScreen: false)) { Color.clear.onAppear { model.opened = true } }
            .fullScreenCover(isPresented: presents(fullScreen: true)) { Color.clear.onAppear { model.opened = true } }
    }

    private func presents(fullScreen: Bool) -> Binding<Bool> {
        Binding {
            model.presents && model.fullScreen == fullScreen
        } set: {
            model.presents = $0
        }
    }
}

private struct CoveredPage: View {
    let model: CoverModel
    @Environment(\.lumenCover) private var cover

    var body: some View {
        Color.clear.onAppear { model.cover = cover }
    }
}
