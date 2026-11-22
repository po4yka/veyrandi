import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import WidgetKit

/// The block of a widget: its name, header symbol, and destination.
enum SurfaceBlock: Hashable, Sendable {
    case cashFlow, budget, accounts, upcoming, netWorth, trip

    var symbol: String {
        switch self {
        case .cashFlow: "chart.bar"
        case .budget: "chart.pie"
        case .accounts: "building.columns"
        case .upcoming: "calendar.badge.clock"
        case .netWorth: "chart.line.uptrend.xyaxis"
        case .trip: "map"
        }
    }

    func name(_ text: SystemSurfaceText) -> String {
        switch self {
        case .cashFlow: text("Cash flow")
        case .budget: text("Budget")
        case .accounts: text("Accounts")
        case .upcoming: text("Upcoming")
        case .netWorth: text("Net worth")
        case .trip: text("Trip")
        }
    }

    func link(_ content: SystemSurfaceContent) -> SystemSurfaceLink {
        let space = content.spaceID
        switch self {
        case .cashFlow: return .overview(spaceID: space, month: content.cashFlow?.period.start)
        case .budget:
            return content.budget.map { .budget(spaceID: space, budgetID: $0.budgetID) } ?? .planning(spaceID: space)
        case .accounts:
            if let rows = content.accounts?.rows, rows.count == 1, let row = rows.first {
                return .account(spaceID: space, unitID: row.unitID)
            }
            return .accounts(spaceID: space)
        case .upcoming: return .upcoming(spaceID: space)
        case .netWorth: return .capital(spaceID: space)
        case .trip: return content.trip.map { .trip(spaceID: space, tripID: $0.tripID) } ?? .overview(spaceID: space)
        }
    }
}

/// Everything that a ready widget view needs for one entry.
struct SurfacePage {
    let snapshot: SystemSurfaceSnapshot
    let content: SystemSurfaceContent
    /// Never `locked`: a locked snapshot has no content.
    let disclosure: SystemSurfaceDisclosure
    let audience: SystemSurfaceAudience
    let family: WidgetFamily
    /// The financial day of the entry. Day counts use it, not the snapshot day.
    let day: FinancialDate
    let text: SystemSurfaceText
    var typeSize: DynamicTypeSize = .large

    /// DESIGN.md section 16: at larger text a small widget keeps its figure and caption and drops its bar,
    /// secondary figures, and status.
    var dropsDetail: Bool { family == .systemSmall && typeSize >= .xxLarge }

    var isAccessory: Bool { [.accessoryInline, .accessoryCircular, .accessoryRectangular].contains(family) }
    var isCompact: Bool { family == .systemSmall || isAccessory }
    var precision: SystemSurfaceText.Precision { isCompact ? .whole : .exact }
    var heroSize: CGFloat { family == .systemSmall ? 34 : 36 }
    var isHidden: Bool { disclosure == .hidden }
    var isGeneric: Bool { disclosure == .generic }
    /// Permitted figures on a surface that others can see while the iPhone is locked.
    var isSensitive: Bool { disclosure == .shown && audience != .homeScreen }
    var isStale: Bool { SystemSurfaceDisplay.isStale(snapshot, on: day) }
    /// The caption for the day of the values. The values are those of the snapshot day; an entry of a later day
    /// names that day and never calls old values today.
    var valuesDay: String { snapshot.day == day ? text("Today") : text.dayMonth(snapshot.day) }
    var time: String { text.time(snapshot.generatedAt, timeZoneID: snapshot.timeZoneID) }
    var space: String { isGeneric ? "" : content.spaceName }
    /// The compact space identifier of a small widget.
    var spaceInitial: String { space.first.map { String($0).uppercased() } ?? "" }
    var currency: String { content.reportingCurrency }

    /// The visible stale fact, which closes the caption.
    var updated: SurfaceCaption.Updated? {
        isStale ? SurfaceCaption.Updated(word: text("Updated \(time)"), time: time) : nil
    }

    /// The label with the spoken stale suffix.
    func spoken(_ label: String) -> String {
        isStale ? text.clauses([label, text("Updated \(time)")]) : label
    }

    /// An amount, or its mask in hidden mode.
    func amount(_ amount: SystemSurfaceAmount?, signed: Bool = false) -> String? {
        if isGeneric { return nil }
        if isHidden { return text.mask(currencyCode: currency) }
        return amount.map { text.money($0, precision: precision, signed: signed) }
    }

    /// "{name}, {space}: {period}, amounts hidden".
    func hiddenLabel(_ block: SurfaceBlock, period: String) -> String {
        text("\(block.name(text)), \(space): \(period), amounts hidden")
    }
}

/// The root of every widget: the placeholder, the missing snapshot, the app lock, the unavailable states, and the
/// ready content with its link.
struct SurfaceWidgetView<Ready: View>: View {
    let block: SurfaceBlock
    let entry: SurfaceEntry
    @ViewBuilder let ready: (SurfacePage) -> Ready
    @Environment(\.widgetFamily) private var family
    @Environment(\.widgetRenderingMode) private var renderingMode
    @Environment(\.showsWidgetContainerBackground) private var showsBackground
    @Environment(\.dynamicTypeSize) private var typeSize

    private var isAccessory: Bool { [.accessoryInline, .accessoryCircular, .accessoryRectangular].contains(family) }

    private var audience: SystemSurfaceAudience {
        .widget(
            accessory: isAccessory, small: family == .systemSmall, showsBackground: showsBackground,
            accented: renderingMode == .accented, vibrant: renderingMode == .vibrant)
    }

    var body: some View {
        let snapshot = currentSnapshot
        state(snapshot)
            .environment(\.surfacePalette, snapshot?.palette ?? .slate)
            .containerBackground(for: .widget) {
                if !isAccessory { Rectangle().fill(.background) }
            }
    }

    private var currentSnapshot: SystemSurfaceSnapshot? {
        #if DEBUG
            if let preview = entry.previewSnapshot { return preview }
        #endif
        return entry.isPlaceholder ? nil : SystemSurfaceSnapshotReader.read()
    }

    @ViewBuilder private func state(_ snapshot: SystemSurfaceSnapshot?) -> some View {
        if entry.isPlaceholder {
            notice(SystemSurfaceText(localeIdentifier: Locale.current.identifier), kind: .loading)
        } else if let snapshot {
            let text = SystemSurfaceText(localeIdentifier: snapshot.localeIdentifier)
            switch snapshot.state {
            case .locked: notice(text, kind: .locked)
            case .unavailable(let reason): notice(text, kind: .unavailable(reason))
            case .ready:
                if let content = entry.selection.content(in: snapshot) {
                    let page = page(snapshot, content: content, text: text)
                    ready(page).privacySensitive(page.disclosure == .shown)
                } else {
                    notice(text, kind: .unavailable(.calculationFailed))
                }
            }
        } else {
            notice(SystemSurfaceText(localeIdentifier: Locale.current.identifier), kind: .noSnapshot)
        }
    }

    private func notice(_ text: SystemSurfaceText, kind: SurfaceNotice.Kind) -> some View {
        SurfaceNotice(block: block, text: text, family: family, kind: kind)
    }

    private func page(
        _ snapshot: SystemSurfaceSnapshot, content: SystemSurfaceContent, text: SystemSurfaceText
    ) -> SurfacePage {
        let zone = TimeZone(identifier: snapshot.timeZoneID) ?? .current
        let day = SystemSurfaceDisplay.financialDay(entry.date, timeZone: zone).map { max($0, snapshot.day) }
        return SurfacePage(
            snapshot: snapshot, content: content,
            disclosure: SystemSurfaceDisplay.disclosure(snapshot, audience: audience), audience: audience,
            family: family, day: day ?? snapshot.day, text: text, typeSize: typeSize)
    }
}

/// A widget without figures: loading, no snapshot, locked, or unavailable.
struct SurfaceNotice: View {
    enum Kind: Hashable {
        case loading, noSnapshot, locked
        case unavailable(SystemSurfaceUnavailableReason)
    }

    let block: SurfaceBlock
    let text: SystemSurfaceText
    let family: WidgetFamily
    let kind: Kind

    private var name: String { block.name(text) }

    private var title: String {
        switch kind {
        case .loading: text("Loading")
        case .noSnapshot: text("Open Veyrandi")
        case .locked: text("Locked")
        case .unavailable(.noSpace): text("No space yet")
        case .unavailable(.noReportingCurrency): text("No currency chosen")
        case .unavailable(.calculationFailed): text("Not available")
        }
    }

    private var caption: String {
        kind == .locked ? text("Open to unlock") : text("Open Veyrandi to update")
    }

    private var symbol: String { kind == .locked ? "lock.fill" : block.symbol }

    private var label: String {
        switch kind {
        case .loading: text("\(name), loading")
        case .locked: text("\(name), locked")
        default: text("\(name), \(title)")
        }
    }

    var body: some View {
        layout
            .redacted(reason: kind == .loading ? .placeholder : [])
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(verbatim: label))
    }

    @ViewBuilder private var layout: some View {
        switch family {
        case .accessoryInline:
            Label {
                Text(verbatim: kind == .locked ? text("\(name) · \(title)") : name)
            } icon: {
                Image(systemName: symbol)
            }
        case .accessoryCircular:
            ZStack {
                AccessoryWidgetBackground()
                Image(systemName: symbol).font(.title3)
            }
        case .accessoryRectangular:
            VStack(alignment: .leading, spacing: 1) {
                Label {
                    Text(verbatim: name)
                } icon: {
                    Image(systemName: block.symbol)
                }.font(.headline)
                Label {
                    Text(verbatim: title)
                } icon: {
                    Image(systemName: symbol)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        default:
            system
        }
    }

    private var system: some View {
        VStack(alignment: .leading, spacing: 4) {
            SurfaceHeader(block: block, text: text, trailing: nil)
            Spacer(minLength: 4)
            Label {
                Text(verbatim: title)
            } icon: {
                Image(systemName: symbol)
            }
            .font(.title3.weight(.semibold))
            .lineLimit(2)
            Text(verbatim: caption).font(.caption).foregroundStyle(.secondary).lineLimit(2)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}
