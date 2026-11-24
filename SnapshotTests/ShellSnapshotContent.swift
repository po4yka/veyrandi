import SwiftUI
import UIKit
@testable import VeyrandiUI

/// The content of a root that the pixel cases host: the large title. The root content needs a ledger session, so the
/// installed-app UI tests check it; a placeholder here would show a screen the app does not have.
///
/// A hosted render cannot draw the system chrome. The software renderer draws no `AppShell` content, no glass, and no
/// toolbar items, and a prominent toolbar button makes the whole image transparent. So this view has no tab bar, no
/// toolbar, and no avatar. The avatar is the one place that shows the space, so no hosted image shows it.
/// Native scene/window privacy is verified by the installed-app E2E tests; this content adds no privacy bridge.
struct ShellSnapshotContent: View {
    let destination: RootDestination

    var body: some View {
        Text.shell(LocalizedStringKey(destination.titleKey))
            .font(.largeTitle.bold())
            .padding(.horizontal, 20)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background { Color(uiColor: .systemBackground).ignoresSafeArea() }
    }
}
