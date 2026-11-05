import AppIntents
import SwiftUI
import VeyrandiApplication
import WidgetKit

/// The Add entry control for Control Center, the Lock Screen, and the Action button. It opens entry in the host
/// app, which fills in the current space. It is the only interactive surface, and it writes nothing.
struct AddEntryControl: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: "dev.po4yka.veyrandi.add") {
            ControlWidgetButton(action: OpenURLIntent(SystemSurfaceLink.add(spaceID: nil).url)) {
                Label {
                    Text(verbatim: SystemSurfaceText.current("Add entry"))
                } icon: {
                    Image(systemName: "plus")
                }
            }
            .tint(SystemSurfaceColor.tint(SystemSurfaceSnapshotReader.read()?.palette ?? .slate))
        }
        .displayName(LocalizedStringResource("Add entry", table: "SystemSurfaces"))
        .description(LocalizedStringResource("Opens a new entry in Veyrandi.", table: "SystemSurfaces"))
    }
}
