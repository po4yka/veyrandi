import SwiftUI
import UIKit
@testable import VeyrandiUI

/// The content of a root that the pixel cases host: the large title, the space name, and the real empty state.
///
/// A hosted render cannot draw the system chrome. The software renderer draws no `AppShell` content, no glass, and no
/// toolbar items, and a prominent toolbar button makes the whole image transparent. So this view has no tab bar, no
/// toolbar, and no avatar. It reads the space from the shell state, like the root chrome does.
/// Native scene/window privacy is verified by the installed-app E2E tests; this content adds no privacy bridge.
struct ShellSnapshotContent: View {
    let destination: RootDestination
    @Environment(ShellState.self) private var state

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text.shell(LocalizedStringKey(destination.titleKey))
                .font(.largeTitle.bold())
            Text(verbatim: state.space.name)
                .font(.subheadline)
                .foregroundStyle(.tint)
            RootEmptyState(destination: destination)
        }
        .padding(.horizontal, 20)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background { Color(uiColor: .systemBackground).ignoresSafeArea() }
    }
}
