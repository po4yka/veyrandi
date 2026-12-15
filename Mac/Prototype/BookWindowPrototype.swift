#if DEBUG
    import SwiftUI

    struct BookWindowPrototypeApp: App {
        static let argument = "-show-book-window-prototype"

        private var arguments: [String] { ProcessInfo.processInfo.arguments }

        var body: some Scene {
            WindowGroup(Text(verbatim: "Veyrandi prototype")) {
                PrototypeBookWindow(
                    selectsFirst: arguments.contains("-select"), edits: arguments.contains("-edit"),
                    hidden: arguments.contains("-hidden")
                )
                .tint(PrototypeLook.tint)
                .environment(\.locale, PrototypeLook.locale)
                .frame(minWidth: 620, minHeight: 560)
            }
            .defaultSize(width: 1240, height: 780)
        }
    }
#endif
