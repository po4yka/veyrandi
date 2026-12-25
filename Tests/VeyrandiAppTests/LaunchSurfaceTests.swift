import SwiftUI
import Testing
import UIKit
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

@testable import Veyrandi
@testable import VeyrandiUI

@MainActor
@Suite("Launch surface", .serialized)
struct LaunchSurfaceTests {
    private static let size = CGSize(width: 402, height: 874)

    @Test("The launch screen has the page color of the app")
    func launchScreenColor() throws {
        let screen = try #require(Bundle.main.object(forInfoDictionaryKey: "UILaunchScreen") as? [String: Any])
        let name = try #require(screen["UIColorName"] as? String)
        let launch = try #require(UIColor(named: name, in: .main, compatibleWith: nil))
        for style in [UIUserInterfaceStyle.light, .dark] {
            let traits = UITraitCollection(userInterfaceStyle: style)
            let shown = try pixel(launch.resolvedColor(with: traits))
            let page = try pixel(UIColor(Lumen.page).resolvedColor(with: traits))
            #expect(shown.isClose(to: page))
        }
    }

    @Test("The first frame has the page color and the placeholders", arguments: [UIUserInterfaceStyle.light, .dark])
    func firstFrame(style: UIUserInterfaceStyle) async throws {
        try await compileShimmer()
        let shell = state()
        shell.setPath([SpaceID().overviewRoute(.unavailableValues)], for: .overview)
        try expectPlaceholders(render(AppShell(state: shell, ledger: nil), style: style), style: style)
    }

    @Test("The app host starts with the same frame when the last opening had an account")
    func firstHostFrame() async throws {
        try await compileShimmer()
        let namespace = UUID()
        try saved(hasAccounts: true).persist(namespace: namespace)
        defer { UserDefaults.standard.removeObject(forKey: NativeOpeningPreference.key(namespace: namespace)) }
        let host = NativeAppView(
            configuration: .init(
                url: URL(filePath: "/dev/null/ledger.sqlite"), spaceID: .init(), deviceID: UUID(),
                localOwner: try .init(displayName: "Owner"), isolatedNamespace: namespace))
        try expectPlaceholders(render(host, style: .light), style: .light)
    }

    @Test("The tab bar and the toolbar are not accessible before the book opens")
    func loadingAccessibility() throws {
        let host = UIHostingController(rootView: AppShell(state: state(), ledger: nil))
        try show(host, style: .light) { _ in
            let tabs = try #require(tabController(in: host))
            #expect(tabs.view.accessibilityElementsHidden)
        }
    }

    @Test("Before the book opens, the tab bar accepts a tap and no control of the page does")
    func loadingTouches() throws {
        let host = UIHostingController(rootView: AppShell(state: state(), ledger: nil))
        try show(host, style: .light) { window in
            let tabs = try #require(tabController(in: host))
            let bar = tabs.tabBar
            let tab = bar.convert(CGPoint(x: bar.bounds.midX, y: bar.bounds.midY), to: window)
            #expect(window.hitTest(tab, with: nil)?.isDescendant(of: bar) == true)
            let page = try #require(tabs.selectedViewController?.view)
            for point in [CGPoint(x: 335, y: 69), CGPoint(x: 60, y: 190), CGPoint(x: 201, y: 400)] {
                #expect(window.hitTest(point, with: nil) === page, "No control takes the touch at \(point)")
            }
        }
    }

    @Test("An opening without accounts shows only the page", arguments: [UIUserInterfaceStyle.light, .dark])
    func firstSetupFrame(style: UIUserInterfaceStyle) throws {
        let image = try render(AppShell(state: state(), ledger: nil, opensSetup: true), style: style)
        let page = try pixel(UIColor(Lumen.page).resolvedColor(with: .init(userInterfaceStyle: style)))
        expectPage(image, rows: 0..<874, color: page)
    }

    @Test("The opening preference keeps the values of the first frame")
    func openingPreference() throws {
        let suite = "launch-surface-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let namespace = UUID()
        let empty = try saved(hasAccounts: false)
        #expect(NativeOpeningPreference.stored(namespace: namespace, in: defaults) == empty)
        let value = NativeOpeningPreference(
            appearance: .init(mode: .dark, palette: .sage),
            interface: try .init(language: .russian, regionCode: "GE", weekStart: .monday), hasAccounts: true,
            cashFlowLeads: false)
        value.persist(namespace: namespace, in: defaults)
        #expect(NativeOpeningPreference.stored(namespace: namespace, in: defaults) == value)
        #expect(NativeOpeningPreference.stored(namespace: nil, in: defaults).hasAccounts == false)
    }

    private func compileShimmer() async throws {
        try await NativeShaderLibrary.library.lumenShimmer(.float2(1, 1), .float(0)).compile(as: .colorEffect)
    }

    private func expectPlaceholders(_ image: Frame, style: UIUserInterfaceStyle) throws {
        let page = try pixel(UIColor(Lumen.page).resolvedColor(with: .init(userInterfaceStyle: style)))
        let edges = [30, 130, 220].flatMap { image.edges(at: $0, rows: 150..<640) }.sorted()
        let shapes = [0, 14, 24, 84, 253, 271, 280, 298, 307, 325]
        let start = edges.first { top in
            shapes.allSatisfy { shape in edges.contains { abs($0 - top - shape) <= 2 } }
        }
        let top = try #require(start, "The caption, figure or text placeholder is missing, edges: \(edges)")
        #expect(edges.contains { (120..<220).contains($0 - top) }, "The flow has a placeholder, edges: \(edges)")
        expectPage(image, rows: 640..<740, color: page)
    }

    private func expectPage(_ image: Frame, rows: Range<Int>, color: Pixel) {
        for column in [20, 201, 380] {
            let shows = image.rows(rows, at: column).allSatisfy { $0.isClose(to: color) }
            #expect(shows, "Only the page shows in column \(column)")
        }
    }

    private func saved(hasAccounts: Bool) throws -> NativeOpeningPreference {
        .init(interface: try .init(), hasAccounts: hasAccounts)
    }

    private func state() -> ShellState {
        ShellState(
            space: .personal(locale: Locale(identifier: "en_US")), now: Date(timeIntervalSince1970: 1_790_000_000))
    }

    private func render(_ view: some View, style: UIUserInterfaceStyle) throws -> Frame {
        try show(UIHostingController(rootView: view), style: style) { window in
            let format = UIGraphicsImageRendererFormat()
            format.scale = 1
            let image = UIGraphicsImageRenderer(size: Self.size, format: format).image { _ in
                window.drawHierarchy(in: window.bounds, afterScreenUpdates: true)
            }
            return try Frame(image)
        }
    }

    private func show<T>(
        _ controller: UIViewController, style: UIUserInterfaceStyle, read: (UIWindow) throws -> T
    ) throws -> T {
        let scene = try #require(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        window.frame = CGRect(origin: .zero, size: Self.size)
        window.overrideUserInterfaceStyle = style
        window.backgroundColor = .magenta
        window.rootViewController = controller
        window.isHidden = false
        defer { window.isHidden = true }
        window.layoutIfNeeded()
        return try read(window)
    }

    private func tabController(in controller: UIViewController) -> UITabBarController? {
        controller as? UITabBarController ?? controller.children.lazy.compactMap { tabController(in: $0) }.first
    }

    private func pixel(_ color: UIColor) throws -> Pixel {
        let size = CGSize(width: 1, height: 1)
        let image = UIGraphicsImageRenderer(size: size).image { context in
            color.setFill()
            context.fill(CGRect(origin: .zero, size: size))
        }
        return try Frame(image).rows(0..<1, at: 0)[0]
    }
}

private struct Pixel {
    let red: Int
    let green: Int
    let blue: Int

    func distance(to other: Pixel) -> Int {
        max(abs(red - other.red), abs(green - other.green), abs(blue - other.blue))
    }

    func isClose(to other: Pixel) -> Bool { distance(to: other) <= 3 }
}

private struct Frame {
    private let bytes: [UInt8]
    private let width: Int

    init(_ image: UIImage) throws {
        let source = try #require(image.cgImage)
        width = source.width
        var bytes = [UInt8](repeating: 0, count: source.width * source.height * 4)
        let space = try #require(CGColorSpace(name: CGColorSpace.sRGB))
        let context = try #require(
            CGContext(
                data: &bytes, width: source.width, height: source.height, bitsPerComponent: 8,
                bytesPerRow: source.width * 4, space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
        context.draw(source, in: CGRect(x: 0, y: 0, width: source.width, height: source.height))
        self.bytes = bytes
    }

    func rows(_ rows: Range<Int>, at column: Int) -> [Pixel] {
        rows.map { row in
            let start = (row * width + column) * 4
            return Pixel(red: Int(bytes[start]), green: Int(bytes[start + 1]), blue: Int(bytes[start + 2]))
        }
    }

    func edges(at column: Int, rows: Range<Int>) -> [Int] {
        let pixels = self.rows(rows, at: column)
        let steps = zip(pixels, pixels.dropFirst()).enumerated()
            .filter { $0.element.0.distance(to: $0.element.1) > 2 }.map { rows.lowerBound + $0.offset }
        return steps.reduce(into: []) { edges, row in
            if edges.last.map({ row - $0 > 2 }) ?? true { edges.append(row) }
        }
    }
}
