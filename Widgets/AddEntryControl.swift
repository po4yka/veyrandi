import AppIntents
import SwiftUI
import VeyrandiApplication
import WidgetKit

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
            .tint(SystemSurfaceColor.solid(SystemSurfaceSnapshotReader.read()?.palette ?? .slate))
        }
        .displayName(LocalizedStringResource("Add entry", table: "SystemSurfaces"))
        .description(LocalizedStringResource("Opens a new entry in Veyrandi.", table: "SystemSurfaces"))
    }
}
