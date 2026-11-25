import SwiftUI
import UIKit
@testable import VeyrandiUI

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
