import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import WidgetKit

enum SurfaceBlock: Hashable, Sendable {
    case cashFlow, budget, accounts, upcoming, netWorth, trip, lifeTime

    var image: Image {
        switch self {
        case .cashFlow: Image("surface-cashflow", bundle: .presentation)
        case .budget: Image("surface-budget", bundle: .presentation)
        case .accounts: Image("tab-capital", bundle: .presentation)
        case .upcoming: Image("tab-planning", bundle: .presentation)
        case .netWorth: Image("surface-networth", bundle: .presentation)
        case .trip: Image("surface-trip", bundle: .presentation)
        case .lifeTime: Image("surface-lifetime", bundle: .presentation)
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
        case .lifeTime: text("Life time")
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
        case .lifeTime: return .overview(spaceID: space)
        }
    }
}

struct SurfacePage {
    let snapshot: SystemSurfaceSnapshot
    let content: SystemSurfaceContent
    let disclosure: SystemSurfaceDisclosure
    let family: WidgetFamily
    let day: FinancialDate
    let text: SystemSurfaceText
    var typeSize: DynamicTypeSize = .large

    var dropsDetail: Bool { family == .systemSmall && typeSize >= .xxLarge }

    var isAccessory: Bool { family.isSurfaceAccessory }
    var isCompact: Bool { family == .systemSmall || isAccessory }
    var precision: SystemSurfaceText.Precision { isCompact ? .whole : .exact }
    var heroSize: CGFloat { family == .systemSmall ? 34 : 36 }
    var isHidden: Bool { disclosure == .hidden }
    var isSensitive: Bool { disclosure == .shown }
    var isStale: Bool { SystemSurfaceDisplay.isStale(snapshot, on: day) }
    var valuesDay: String { snapshot.day == day ? text("Today") : text.dayMonth(snapshot.day) }
    var spokenValuesDay: String { isStale ? text.spokenDayMonth(snapshot.day) : text("today") }
    var time: String { text.time(snapshot.generatedAt, timeZoneID: snapshot.timeZoneID) }
    var space: String { content.spaceName }
    var spaceInitial: String { isHidden ? space : space.first.map { String($0).uppercased(with: text.locale) } ?? "" }
    var currency: String { content.reportingCurrency }

    var updated: SurfaceCaption.Updated? {
        isStale ? SurfaceCaption.Updated(word: text("Updated \(time)"), time: time) : nil
    }

    func spoken(_ label: String) -> String {
        isStale ? text.clauses([label, text("Updated \(time)")]) : label
    }

    func amount(_ amount: SystemSurfaceAmount?, signed: Bool = false) -> String? {
        if isHidden { return text.mask(currencyCode: currency) }
        return amount.map { text.money($0, precision: precision, signed: signed) }
    }

    func hiddenLabel(_ block: SurfaceBlock, name: String? = nil, period: String) -> String {
        text("\(name ?? block.name(text)), \(space): \(period), amounts hidden")
    }
}

struct SurfaceWidgetView<Ready: View>: View {
    let block: SurfaceBlock
    let entry: SurfaceEntry
    @ViewBuilder let ready: (SurfacePage) -> Ready
    @Environment(\.widgetFamily) private var family
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.locale) private var locale

    private var isAccessory: Bool { family.isSurfaceAccessory }

    var body: some View {
        let snapshot = currentSnapshot
        state(snapshot)
            .environment(\.surfacePalette, snapshot?.palette ?? .slate)
            .surfaceBackground(isAccessory: isAccessory)
    }

    private var currentSnapshot: SystemSurfaceSnapshot? {
        #if DEBUG
            if let preview = entry.previewSnapshot { return preview }
        #endif
        if entry.isSample { return SurfaceSample.snapshot(on: entry.date, localeIdentifier: locale.identifier) }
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
                    ready(page).privacySensitive(page.isSensitive)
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
            snapshot: snapshot, content: content, disclosure: SystemSurfaceDisplay.disclosure(snapshot),
            family: family, day: day ?? snapshot.day, text: text, typeSize: typeSize)
    }
}

struct SurfaceNotice: View {
    enum Kind: Hashable {
        case loading, noSnapshot, locked, hidden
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
        case .hidden: text("Amounts are hidden")
        case .unavailable(.noSpace): text("No space yet")
        case .unavailable(.noReportingCurrency): text("No currency chosen")
        case .unavailable(.calculationFailed): text("Not available")
        }
    }

    private var caption: String? {
        switch kind {
        case .locked: text("Open to unlock")
        case .hidden: nil
        default: text("Open Veyrandi to update")
        }
    }

    private var image: Image {
        switch kind {
        case .locked: Image(systemName: "lock.fill")
        case .hidden: Image(systemName: "eye.slash")
        default: block.image
        }
    }

    private var label: String {
        switch kind {
        case .loading: text("\(name), loading")
        case .locked: text("\(name), locked")
        case .hidden: text("\(name), amounts hidden")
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
        #if os(iOS)
            case .accessoryInline:
                Label {
                    Text(verbatim: kind == .locked ? text("\(name) · \(title)") : name)
                } icon: {
                    image
                }
            case .accessoryCircular:
                ZStack {
                    AccessoryWidgetBackground()
                    image.font(.title3)
                }
            case .accessoryRectangular:
                VStack(alignment: .leading, spacing: 1) {
                    Label {
                        Text(verbatim: name)
                    } icon: {
                        block.image
                    }.font(VeyrandiTypography.allo(.body, weight: .medium))
                    Label {
                        Text(verbatim: title)
                    } icon: {
                        image
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
        #endif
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
                image
            }
            .font(VeyrandiTypography.allo(.body, weight: .medium))
            .lineLimit(2)
            if let caption {
                Text(verbatim: caption).font(VeyrandiTypography.allo(.footnote)).foregroundStyle(.secondary).lineLimit(
                    2)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

extension View {
    func surfaceBackground(isAccessory: Bool) -> some View {
        containerBackground(for: .widget) {
            if !isAccessory { Rectangle().fill(.background) }
        }
    }
}

private extension WidgetFamily {
    var isSurfaceAccessory: Bool {
        #if os(iOS)
            [.accessoryInline, .accessoryCircular, .accessoryRectangular].contains(self)
        #else
            false
        #endif
    }
}
