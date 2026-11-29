import Foundation
import VeyrandiUI

@MainActor
enum NativeDisplayUnitPreference {
    static func attach(to shell: ShellState, namespace: UUID?) {
        let key = "dev.po4yka.veyrandi.display.lifeTimeUnit" + (namespace.map { ".\($0.uuidString)" } ?? "")
        shell.lifeTimeUnit = UserDefaults.standard.bool(forKey: key)
        shell.lifeTimeUnitDidChange = { UserDefaults.standard.set($0, forKey: key) }
    }
}
