import AppKit
import Carbon.HIToolbox
import Observation
import SwiftUI
import VeyrandiPresentation

@MainActor
@Observable
final class MacQuickEntry {
    struct Request: Equatable {
        let id = UUID()
        let date = Date.now
        let window: UUID?
    }

    enum Status: Equatable {
        case off
        case active
        case problem(MacQuickEntryShortcut.Problem)
        case taken
    }

    private struct WindowLink {
        weak var window: NSWindow?
    }

    static let shared = MacQuickEntry()
    static let key = VeyrandiMacApp.setting("macQuickEntryShortcut")

    private(set) var request: Request?
    private(set) var shortcut: MacQuickEntryShortcut?
    private(set) var status = Status.off
    @ObservationIgnored var openBook: OpenWindowAction?
    @ObservationIgnored private var windows: [UUID: WindowLink] = [:]
    @ObservationIgnored private var hotKey: EventHotKeyRef?
    @ObservationIgnored private var handler: EventHandlerRef?

    func start() {
        guard handler == nil else { return }
        var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        let installed = InstallEventHandler(
            GetApplicationEventTarget(),
            { _, _, _ in
                MainActor.assumeIsolated { MacQuickEntry.shared.ask() }
                return noErr
            }, 1, &spec, nil, &handler)
        if installed != noErr { handler = nil }
        shortcut = MacQuickEntryShortcut.stored(UserDefaults.standard.string(forKey: Self.key))
        apply()
    }

    func change(_ next: MacQuickEntryShortcut?) -> Status {
        if let problem = next?.problem(reserved: Self.systemShortcuts()) { return .problem(problem) }
        let previous = shortcut
        shortcut = next
        apply()
        if status == .taken {
            shortcut = previous
            apply()
            return .taken
        }
        UserDefaults.standard.set(next?.storage ?? "", forKey: Self.key)
        return status
    }

    func pause() { unregister() }

    func resume() { apply() }

    func ask() {
        NSApp.activate()
        let order = NSApp.orderedWindows
        let open = windows.compactMap { id, link in link.window.map { (id: id, window: $0) } }
        let target = open.min { (order.firstIndex(of: $0.window) ?? .max) < (order.firstIndex(of: $1.window) ?? .max) }
        if let target {
            if target.window.isMiniaturized { target.window.deminiaturize(nil) }
            target.window.makeKeyAndOrderFront(nil)
            request = Request(window: target.id)
        } else if let openBook {
            request = Request(window: nil)
            openBook(id: "book")
        }
    }

    func take(_ value: Request, window: UUID) -> Bool {
        guard request == value, value.window == nil || value.window == window,
            Date.now.timeIntervalSince(value.date) < 10
        else { return false }
        request = nil
        return true
    }

    func attach(_ window: NSWindow?, id: UUID) {
        windows[id] = window.map { WindowLink(window: $0) }
    }

    func detach(_ id: UUID) {
        windows[id] = nil
    }

    private func apply() {
        unregister()
        guard let shortcut, handler != nil else { status = .off; return }
        if let problem = shortcut.problem(reserved: Self.systemShortcuts()) {
            status = .problem(problem)
            return
        }
        var reference: EventHotKeyRef?
        let result = RegisterEventHotKey(
            shortcut.keyCode, shortcut.carbonModifiers, EventHotKeyID(signature: 0x5652_4E44, id: 1),
            GetApplicationEventTarget(), OptionBits(kEventHotKeyExclusive), &reference)
        hotKey = reference
        status = result == noErr && reference != nil ? .active : .taken
    }

    private func unregister() {
        if let hotKey { UnregisterEventHotKey(hotKey) }
        hotKey = nil
    }

    private static func systemShortcuts() -> [MacQuickEntryShortcut] {
        var list: Unmanaged<CFArray>?
        guard CopySymbolicHotKeys(&list) == noErr, let items = list?.takeRetainedValue() as? [[String: Any]]
        else { return [] }
        return items.compactMap { item in
            guard (item[kHISymbolicHotKeyEnabled] as? Bool) == true,
                let code = (item[kHISymbolicHotKeyCode] as? NSNumber)?.uint32Value,
                let flags = (item[kHISymbolicHotKeyModifiers] as? NSNumber)?.uint32Value
            else { return nil }
            return MacQuickEntryShortcut(keyCode: code, carbon: flags)
        }
    }
}

extension MacQuickEntryShortcut {
    init(keyCode: UInt32, carbon: UInt32) {
        self.init(
            keyCode: keyCode, key: "", control: carbon & UInt32(controlKey) != 0,
            option: carbon & UInt32(optionKey) != 0, shift: carbon & UInt32(shiftKey) != 0,
            command: carbon & UInt32(cmdKey) != 0)
    }

    init?(event: NSEvent) {
        guard let characters = event.charactersIgnoringModifiers?.uppercased(), characters.count == 1,
            let scalar = characters.unicodeScalars.first, !(0xF700...0xF8FF).contains(scalar.value),
            !CharacterSet.controlCharacters.union(.whitespacesAndNewlines).contains(scalar)
        else { return nil }
        let flags = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
        self.init(
            keyCode: UInt32(event.keyCode), key: characters, control: flags.contains(.control),
            option: flags.contains(.option), shift: flags.contains(.shift), command: flags.contains(.command))
    }

    var carbonModifiers: UInt32 {
        (control ? UInt32(controlKey) : 0) | (option ? UInt32(optionKey) : 0) | (shift ? UInt32(shiftKey) : 0)
            | (command ? UInt32(cmdKey) : 0)
    }
}

struct MacQuickEntryTarget: ViewModifier {
    let window: UUID
    let ready: Bool
    let begin: () -> Void
    @Environment(\.openWindow) private var openWindow

    func body(content: Content) -> some View {
        content
            .background(MacWindowReader { MacQuickEntry.shared.attach($0, id: window) })
            .onAppear { MacQuickEntry.shared.openBook = openWindow }
            .onDisappear { MacQuickEntry.shared.detach(window) }
            .onChange(of: MacQuickEntry.shared.request, initial: true) { take() }
            .onChange(of: ready) { take() }
    }

    private func take() {
        guard ready, let request = MacQuickEntry.shared.request else { return }
        if MacQuickEntry.shared.take(request, window: window) { begin() }
    }
}

private struct MacWindowReader: NSViewRepresentable {
    let found: (NSWindow?) -> Void

    final class Reader: NSView {
        var found: ((NSWindow?) -> Void)?

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            found?(window)
        }
    }

    func makeNSView(context: Context) -> Reader {
        let view = Reader()
        view.found = found
        return view
    }

    func updateNSView(_ view: Reader, context: Context) {
        view.found = found
    }
}

struct MacQuickEntryField: View {
    @State private var recording = false
    @State private var monitor: Any?
    @State private var note: MacQuickEntry.Status?
    private let entry = MacQuickEntry.shared

    var body: some View {
        LabeledContent("Add from any app") {
            HStack {
                Button {
                    if recording { stop() } else { record() }
                } label: {
                    if recording {
                        Text("Type a shortcut")
                    } else if let shortcut = entry.shortcut {
                        Text(verbatim: shortcut.label)
                    } else {
                        Text("None")
                    }
                }
                .accessibilityIdentifier("quickEntryShortcut")
                if entry.shortcut != nil, !recording {
                    Button("Remove") { note = entry.change(nil) }
                }
            }
        }
        .onDisappear { stop() }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.willResignActiveNotification)) { _ in
            stop()
        }
        if let message = Self.message(note ?? entry.status) {
            Text(message).font(Font.allo(.footnote)).foregroundStyle(.secondary)
        }
    }

    private func record() {
        note = nil
        entry.pause()
        recording = true
        monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            if event.keyCode == UInt16(kVK_Escape) {
                stop()
            } else if let next = MacQuickEntryShortcut(event: event) {
                note = entry.change(next)
                stop()
            }
            return nil
        }
    }

    private func stop() {
        if let monitor { NSEvent.removeMonitor(monitor) }
        monitor = nil
        guard recording else { return }
        recording = false
        entry.resume()
    }

    private static func message(_ status: MacQuickEntry.Status) -> LocalizedStringKey? {
        switch status {
        case .off: nil
        case .active: "Press this shortcut in any app to add a record in Veyrandi."
        case .problem(.needsControl): "Use Control with Option or Command."
        case .problem(.system): "macOS uses this shortcut. Choose another one."
        case .taken: "Another app uses this shortcut. Choose another one."
        }
    }
}
