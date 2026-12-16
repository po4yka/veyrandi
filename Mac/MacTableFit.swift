import AppKit
import SwiftUI

struct MacTableFit: NSViewRepresentable {
    let columns: [Bool]

    final class Probe: NSView {
        private var scheduled = false
        private var columns: [NSUserInterfaceItemIdentifier] = []

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            NotificationCenter.default.removeObserver(self, name: NSView.frameDidChangeNotification, object: nil)
            guard window != nil else { return }
            NotificationCenter.default.addObserver(
                self, selector: #selector(resized), name: NSView.frameDidChangeNotification, object: nil)
            schedule()
        }

        override func hitTest(_ point: NSPoint) -> NSView? { nil }

        @objc private func resized(_ notification: Notification) {
            guard let table = notification.object as? NSTableView, table.window === window else { return }
            schedule()
        }

        func schedule() {
            guard !scheduled else { return }
            scheduled = true
            Task { [weak self] in
                self?.scheduled = false
                self?.fit()
            }
        }

        private func fit() {
            guard let root = window?.contentView else { return }
            let center = convert(NSPoint(x: bounds.midX, y: bounds.midY), to: nil)
            guard let table = Self.table(in: root, at: center), let clip = table.enclosingScrollView?.contentView,
                (table.headerView?.resizedColumn ?? -1) < 0
            else { return }
            let current = table.tableColumns.filter { !$0.isHidden }.map(\.identifier)
            let end = table.rect(ofColumn: table.numberOfColumns - 1).maxX
            guard current != columns || end > clip.bounds.width else { return }
            columns = current
            table.sizeToFit()
            table.setFrameSize(NSSize(width: clip.bounds.width, height: table.frame.height))
        }

        private static func table(in view: NSView, at point: NSPoint) -> NSTableView? {
            if let table = view as? NSTableView, let scroll = table.enclosingScrollView,
                scroll.convert(scroll.bounds, to: nil).contains(point)
            {
                return table
            }
            for child in view.subviews {
                if let table = table(in: child, at: point) { return table }
            }
            return nil
        }
    }

    func makeNSView(context: Context) -> Probe { Probe() }

    func updateNSView(_ view: Probe, context: Context) { view.schedule() }
}
