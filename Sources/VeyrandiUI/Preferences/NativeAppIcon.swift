public import Observation
public import SwiftUI

public enum NativeAppIcon: String, CaseIterable, Sendable {
    case coinBars
    case dollarSign
    case noSign
    case spindle

    public var alternateName: String? {
        switch self {
        case .coinBars: nil
        case .dollarSign: "VeyrandiCoin"
        case .noSign: "VeyrandiCoinPlain"
        case .spindle: "VeyrandiSpindle"
        }
    }

    public var previewName: String {
        switch self {
        case .coinBars: "AppIconCoinBars"
        case .dollarSign: "AppIconDollarSign"
        case .noSign: "AppIconNoSign"
        case .spindle: "AppIconSpindle"
        }
    }
}

@MainActor
public protocol NativeAppIconSystem {
    var alternateIconName: String? { get }
    func setAlternateIconName(_ alternateIconName: String?) async throws
}

@MainActor
@Observable
public final class NativeAppIconSession {
    public private(set) var icon: NativeAppIcon?
    public private(set) var isChanging = false
    public private(set) var failed = false
    private let system: any NativeAppIconSystem

    public init(system: any NativeAppIconSystem) {
        self.system = system
        icon = Self.shown(by: system)
    }

    public func select(_ icon: NativeAppIcon) async {
        guard !isChanging else { return }
        failed = false
        guard icon != self.icon else { return }
        isChanging = true
        defer { isChanging = false }
        do {
            try await system.setAlternateIconName(icon.alternateName)
        } catch {
            failed = true
        }
        self.icon = Self.shown(by: system)
    }

    private static func shown(by system: any NativeAppIconSystem) -> NativeAppIcon? {
        let name = system.alternateIconName
        return NativeAppIcon.allCases.first { $0.alternateName == name }
    }
}

extension EnvironmentValues {
    @Entry public var nativeAppIconSession: NativeAppIconSession?
}
