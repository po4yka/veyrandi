#if DEBUG
    import AppKit
    import SwiftUI
    import VeyrandiPresentation

    struct PrototypeAmountOrder: Comparable {
        let foreign: Bool
        let currency: String
        let amount: Decimal

        static func < (first: PrototypeAmountOrder, second: PrototypeAmountOrder) -> Bool {
            (first.foreign ? 1 : 0, first.currency, first.amount) < (
                second.foreign ? 1 : 0, second.currency, second.amount
            )
        }
    }

    extension PrototypeRecord {
        var amountOrder: PrototypeAmountOrder {
            PrototypeAmountOrder(foreign: currency != PrototypeLook.bookCurrency, currency: currency, amount: amount)
        }
    }

    struct PrototypeRecordCell: View {
        let record: PrototypeRecord
        let showsAccount: Bool

        private var title: String {
            record.payee.isEmpty ? (record.category.isEmpty ? record.kind.title : record.category) : record.payee
        }

        private var detail: String {
            var parts = [String]()
            if !record.payee.isEmpty, !record.category.isEmpty { parts.append(record.category) }
            if record.kind != .expense { parts.append(record.kind.title) }
            if showsAccount { parts.append(record.account) }
            return parts.joined(separator: " · ")
        }

        var body: some View {
            HStack(spacing: 12) {
                PrototypeCategoryMark(category: record.category)
                VStack(alignment: .leading, spacing: 0) {
                    Text(title).font(Font.allo(.body)).lineLimit(1)
                    if !detail.isEmpty {
                        Text(detail).font(Font.allo(.footnote)).modifier(PrototypeSecondaryInk()).lineLimit(1)
                    }
                }
            }
            .padding(.vertical, 4)
        }
    }

    struct PrototypeAmountText: View {
        let record: PrototypeRecord
        let hidden: Bool
        @Environment(\.backgroundProminence) private var prominence

        var body: some View {
            Text(PrototypeFigures.plain(record.amount, record.currency, signed: record.amount > 0, hidden: hidden))
                .font(Font.allo(.body))
                .monospacedDigit()
                .foregroundStyle(
                    record.kind == .income && !hidden && prominence != .increased ? Lumen.income : Color.primary
                )
                .lineLimit(1)
                .fixedSize()
        }
    }

    struct PrototypeDayHeader: View {
        let day: Date
        let records: [PrototypeRecord]
        let hidden: Bool

        private var title: String {
            let date = day.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day())
            return day == PrototypeBook.today ? "\(PrototypeWords.today) · \(date)" : date
        }

        private var totals: String {
            Dictionary(grouping: records, by: \.currency)
                .map { ($0.key, $0.value.reduce(Decimal.zero) { $0 + $1.amount }) }
                .sorted { $0.0 < $1.0 }
                .map { PrototypeFigures.plain($0.1, $0.0, signed: $0.1 > 0, hidden: hidden) }
                .joined(separator: "  ")
        }

        var body: some View {
            HStack {
                Text(title)
                Spacer()
                Text(totals).monospacedDigit()
            }
            .font(Font.allo(.subheadline, weight: .medium))
            .foregroundStyle(Lumen.secondaryInk)
        }
    }

    struct PrototypeDayOrderButton: View {
        static var leading: CGFloat {
            32 + NSTableHeaderCell(textCell: PrototypeWords.record).attributedStringValue.size().width
        }

        let order: SortOrder
        let flip: () -> Void

        var body: some View {
            Button(action: flip) {
                Label(
                    order == .forward ? PrototypeWords.oldest : PrototypeWords.newest,
                    systemImage: order == .forward ? "arrow.up" : "arrow.down"
                )
                .font(Font.allo(.footnote, weight: .medium))
                .foregroundStyle(Lumen.secondaryInk)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(Lumen.secondaryInk.opacity(0.12), in: .capsule)
                .contentShape(.capsule)
            }
            .buttonStyle(.plain)
            .help(order == .forward ? PrototypeWords.showNewest : PrototypeWords.showOldest)
        }
    }

    @MainActor enum PrototypeTableFit {
        private static var trimmed = Set<ObjectIdentifier>()

        static func apply() {
            for window in NSApp.windows { if let view = window.contentView { fit(view) } }
        }

        private static func fit(_ view: NSView) {
            if let table = view as? NSTableView, table.numberOfColumns > 1 {
                table.columnAutoresizingStyle = .firstColumnOnlyAutoresizingStyle
                table.sizeToFit()
                trim(table)
            }
            view.subviews.forEach(fit)
        }

        private static func trim(_ table: NSTableView) {
            guard let clip = table.enclosingScrollView?.contentView, let header = table.headerView else { return }
            let update: @MainActor () -> Void = {
                guard let layer = clip.layer else { return }
                let mask = layer.mask ?? CALayer()
                mask.backgroundColor = NSColor.black.cgColor
                CATransaction.begin()
                CATransaction.setDisableActions(true)
                var band = clip.bounds
                band.origin.y += header.frame.height
                band.size.height -= header.frame.height
                mask.frame = band
                CATransaction.commit()
                layer.mask = mask
            }
            update()
            guard trimmed.insert(ObjectIdentifier(clip)).inserted else { return }
            clip.postsBoundsChangedNotifications = true
            clip.postsFrameChangedNotifications = true
            for name in [NSView.boundsDidChangeNotification, NSView.frameDidChangeNotification] {
                NotificationCenter.default.addObserver(forName: name, object: clip, queue: .main) { _ in
                    MainActor.assumeIsolated(update)
                }
            }
        }
    }
#endif
