import SwiftUI
import VeyrandiCore

@MainActor
public struct HomeView: View {
    public init() {}

    public var body: some View {
        NavigationStack {
            ContentUnavailableView {
                Label {
                    Text("Ready to build", bundle: VeyrandiTypography.localizationBundle)
                        .font(VeyrandiTypography.font(.title))
                        .lineLimit(nil)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityIdentifier("home.title")
                } icon: {
                    Image(systemName: "hammer")
                }
            } description: {
                Text("The app is ready for its first feature.", bundle: VeyrandiTypography.localizationBundle)
                    .font(VeyrandiTypography.font(.body))
                    .accessibilityIdentifier("home.description")
            }
            .navigationTitle(AppIdentity.name)
        }
    }
}

#Preview {
    HomeView()
}
