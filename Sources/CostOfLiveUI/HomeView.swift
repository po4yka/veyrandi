import CostOfLiveCore
import SwiftUI

@MainActor
public struct HomeView: View {
    public init() {}

    public var body: some View {
        NavigationStack {
            ContentUnavailableView {
                Label("Ready to build", systemImage: "hammer")
            } description: {
                Text("The app is ready for its first feature.")
            }
            .navigationTitle(AppIdentity.name)
        }
    }
}

#Preview {
    HomeView()
}
