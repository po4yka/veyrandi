import Foundation

struct MacQuickEntryShortcut: Codable, Equatable, Sendable {
    enum Problem: Equatable, Sendable {
        case needsControl
        case system
    }

    let keyCode: UInt32
    let key: String
    var control = false
    var option = false
    var shift = false
    var command = false

    static let standard = MacQuickEntryShortcut(keyCode: 45, key: "N", control: true, option: true, command: true)

    static let fixed: [MacQuickEntryShortcut] = [
        .init(keyCode: 3, key: "F", control: true, command: true),
        .init(keyCode: 12, key: "Q", control: true, command: true),
        .init(keyCode: 49, key: "", control: true, command: true),
    ]

    var storage: String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys
        do {
            return String(bytes: try encoder.encode(self), encoding: .utf8) ?? ""
        } catch {
            return ""
        }
    }

    var label: String {
        (control ? "⌃" : "") + (option ? "⌥" : "") + (shift ? "⇧" : "") + (command ? "⌘" : "") + key
    }

    func matches(_ other: MacQuickEntryShortcut) -> Bool {
        keyCode == other.keyCode && control == other.control && option == other.option && shift == other.shift
            && command == other.command
    }

    func problem(reserved: [MacQuickEntryShortcut]) -> Problem? {
        guard control, option || command else { return .needsControl }
        return (reserved + Self.fixed).contains(where: matches) ? .system : nil
    }

    static func stored(_ value: String?) -> MacQuickEntryShortcut? {
        guard let value else { return standard }
        return MacQuickEntryShortcut(storage: value)
    }
}

extension MacQuickEntryShortcut {
    init?(storage: String) {
        do {
            self = try JSONDecoder().decode(Self.self, from: Data(storage.utf8))
        } catch {
            return nil
        }
    }
}
