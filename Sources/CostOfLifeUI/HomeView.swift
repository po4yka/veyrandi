import CostOfLifeCore
import SwiftUI

@MainActor
public struct HomeView: View {
    public init() {}

    public var body: some View {
        NavigationStack {
            ContentUnavailableView {
                Label {
                    Text("Ready to build")
                        .font(CoLTypography.font(.title))
                        .lineLimit(nil)
                        .fixedSize(horizontal: false, vertical: true)
                } icon: {
                    Image(systemName: "hammer")
                }
            } description: {
                Text("The app is ready for its first feature.")
                    .font(CoLTypography.font(.body))
            }
            .navigationTitle(AppIdentity.name)
        }
    }
}

#Preview {
    HomeView()
}
