#if os(iOS) && DEBUG
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiPresentation

    private struct NativeAIRouteMapPreview: View {
        @State private var route = NativeAIRoute.onDevice
        @State private var reviews = true

        private var preferences: NativeAIPreferences {
            NativeAIPreferences(
                route: route, models: [.openRouter: "sample/model"], reviewsBeforeSending: reviews)
        }

        var body: some View {
            LumenForm {
                Section {
                    NativeAIRouteMap(target: NativeAIDataRoute(preferences))
                    Toggle(isOn: $reviews) { Text(verbatim: "Review") }
                }
                Section {
                    button("Off", .off)
                    button("Device", .onDevice)
                    ForEach(NativeAIProvider.allCases, id: \.self) { button($0.name, .cloud($0)) }
                }
            }
        }

        private func button(_ title: String, _ value: NativeAIRoute) -> some View {
            Button {
                route = value
            } label: {
                Text(verbatim: title)
            }
        }
    }

    #Preview("Data route") { NativeAIRouteMapPreview() }
#endif
