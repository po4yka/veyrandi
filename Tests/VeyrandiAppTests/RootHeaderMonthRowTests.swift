import Combine
import SwiftUI
import Testing
import UIKit

@testable import VeyrandiUI

@MainActor
struct RootHeaderMonthRowTests {
    @Test("The root header keeps the month row when the unit switch appears and goes away")
    func rowDuringAChangeOfTheHeader() throws {
        let shell = ShellState(space: .personal(locale: Locale(identifier: "en_US")), now: .now)
        let log = RowLog()
        let scene = try #require(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        window.rootViewController = UIHostingController(
            rootView: NativeRootHeader(placement: .scroll, period: AnyView(LoggedRow(log: log))).environment(shell))
        window.isHidden = false
        defer { window.isHidden = true }
        for unit in [false, true, false] {
            shell.lifeTimeUnit = unit
            window.layoutIfNeeded()
            #expect(log.unit == unit)
            #expect(log.rows == 1)
        }
    }
}

@MainActor private final class RowLog {
    var rows = 0
    var unit: Bool?
}

@MainActor private final class LoggedRowState: ObservableObject {
    init(log: RowLog) { log.rows += 1 }
}

private struct LoggedRow: View {
    let log: RowLog
    @Environment(ShellState.self) private var shell
    @StateObject private var state: LoggedRowState

    init(log: RowLog) {
        self.log = log
        _state = StateObject(wrappedValue: LoggedRowState(log: log))
    }

    var body: some View {
        log.unit = shell.lifeTimeUnit
        return Text(verbatim: "September")
    }
}
