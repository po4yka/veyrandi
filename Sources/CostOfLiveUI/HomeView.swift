import CostOfLiveCore
import SwiftUI

@MainActor
public struct HomeView: View {
    public init() {}

    public var body: some View {
        NavigationStack {
            ContentUnavailableView {
                Label {
                    Text("Ready to build")
                        .lineLimit(nil)
                        .fixedSize(horizontal: false, vertical: true)
                } icon: {
                    Image(systemName: "hammer")
                }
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
