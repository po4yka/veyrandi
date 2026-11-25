public enum ShellCommand: Hashable, Sendable {
    case add
    case search
    case settings
    case back
    case show(RootDestination)
}

extension ShellState {
    public func canRun(_ command: ShellCommand, recordPanes: Bool) -> Bool {
        guard sheet == nil else { return false }
        guard command == .back else { return true }
        if recordPanes, selection == .transactions { return !recordPanePath.isEmpty }
        return !path(for: selection).isEmpty
    }

    public func run(_ command: ShellCommand, recordPanes: Bool) {
        guard canRun(command, recordPanes: recordPanes) else { return }
        switch command {
        case .add: present(.add, from: "shell.toolbar.add")
        case .settings: present(.settings, from: "shell.toolbar.avatar")
        case .search:
            selection = .transactions
            if recordPanes { setRecordPanePath([]) } else { setPath([], for: .transactions) }
            transactions.isSearchPresented = true
        case .back: setPath(Array(path(for: selection).dropLast()), for: selection)
        case let .show(destination): selection = destination
        }
    }
}
