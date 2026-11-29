#if os(iOS) && DEBUG
    public import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    public struct RootHeaderGallery: View {
        public init() {}

        public var body: some View {
            let defaults = UserDefaults.standard
            let variants = RootHeaderVariant.allCases
            let index = min(max(defaults.integer(forKey: "root-header-variant"), 0), variants.count - 1)
            RootHeaderVariants(variant: variants[index], showsSelector: !defaults.bool(forKey: "root-header-bare"))
                .preferredColorScheme(defaults.bool(forKey: "root-header-dark") ? .dark : nil)
        }
    }

    private enum RootHeaderVariant: String, CaseIterable, Identifiable {
        case current = "Current"
        case joined = "Switch in row"
        case accessory = "Notice at tab bar"
        case titleSwitch = "Switch in title"
        var id: Self { self }

        var usesAccessory: Bool { self != .current && self != .joined }
    }

    private struct RootHeaderNotice: View {
        var stacked = false
        @Environment(\.dynamicTypeSize) private var textSize

        var body: some View {
            if textSize.isAccessibilitySize, !stacked {
                Menu {
                    Button {
                    } label: {
                        Text(verbatim: "Start with my data")
                    }
                } label: {
                    HStack(spacing: 8) {
                        name.lineLimit(1)
                        Spacer(minLength: 0)
                        Image(systemName: "chevron.up.chevron.down").font(.subheadline)
                    }
                    .frame(minHeight: 44)
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
            } else {
                row
            }
        }

        private var row: some View {
            HStack(spacing: 12) {
                if stacked {
                    VStack(alignment: .leading, spacing: 2) {
                        name
                        date.font(.caption)
                    }
                } else {
                    ViewThatFits(in: .horizontal) {
                        HStack(alignment: .firstTextBaseline, spacing: 4) {
                            name
                            Text(verbatim: "·").foregroundStyle(Lumen.secondaryInk)
                            date.font(.subheadline)
                        }
                        name
                    }
                    .lineLimit(1)
                }
                Spacer(minLength: 0)
                Button {
                } label: {
                    Text(verbatim: "Start with my data").font(.subheadline).frame(minHeight: 44)
                }
                .buttonStyle(.borderless)
            }
        }

        private var name: some View {
            Text(verbatim: "Example data").font(.subheadline.bold())
        }

        private var date: some View {
            Text(verbatim: "24 Sep 2026").foregroundStyle(Lumen.secondaryInk)
        }
    }

    private struct RootHeaderVariantPage: View {
        let variant: RootHeaderVariant
        @State private var selection = 0
        @Environment(\.dynamicTypeSize) private var textSize

        private var switchInTitle: Bool { variant == .titleSwitch && !textSize.isAccessibilitySize }

        private static let months: [RootPeriodItem] = [
            .init(id: 0, name: "September", caption: "+1 979,03 € in progress", selectedCaption: "2026"),
            .init(id: 1, name: "August", caption: "+412,10 €", selectedCaption: "2026"),
            .init(id: 2, name: "July", caption: "−88,40 €", selectedCaption: "2026"),
            .init(id: 3, name: "June", caption: "+1 204,00 €", selectedCaption: "2026"),
            .init(id: 4, name: "May", caption: "+96,00 €", selectedCaption: "2026"),
            .init(id: 5, name: "April", caption: "−310,25 €", selectedCaption: "2026"),
        ]

        var body: some View {
            ScrollView {
                VStack(alignment: .leading, spacing: 28) {
                    header
                    hero.padding(.horizontal, Lumen.pageMargin)
                    VStack(alignment: .leading, spacing: Lumen.cardGap) {
                        ForEach(["Accounts", "Upcoming", "Categories"], id: \.self) { title in
                            VStack(alignment: .leading, spacing: 10) {
                                LumenCardHeader(title: LocalizedStringKey(title), symbol: "wallet.bifold")
                                LumenMoneyText(money: Money.ifValid("13801.50", currency: .eur), size: .card)
                                LumenPlaceholder(width: 180)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .lumenCard()
                        }
                    }
                    .padding(.horizontal, Lumen.pageMargin)
                }
                .padding(.bottom, 32)
            }
            .background {
                Lumen.page.ignoresSafeArea()
                LumenBackdrop(mood: .surplus)
            }
            .navigationTitle(Text(verbatim: "Overview"))
            .toolbarTitleDisplayMode(.large)
            .toolbar { toolbar }
        }

        @ViewBuilder private var header: some View {
            switch variant {
            case .current:
                VStack(alignment: .leading, spacing: 28) {
                    splitRows
                    RootHeaderNotice(stacked: true)
                        .padding(.horizontal, 16).padding(.vertical, 4)
                        .background(.fill.quaternary, in: RoundedRectangle(cornerRadius: Lumen.cardRadius / 2))
                }
            case .joined:
                VStack(alignment: .leading, spacing: 12) {
                    joinedRow
                    RootHeaderNotice().padding(.horizontal, Lumen.pageMargin)
                }
            case .accessory:
                joinedRow
            case .titleSwitch:
                if switchInTitle { periodRow } else { splitRows }
            }
        }

        private var splitRows: some View {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 0) {
                    Spacer(minLength: 0)
                    NativeUnitSwitch()
                }
                .padding(.horizontal, 16)
                periodRow
            }
        }

        private var joinedRow: some View {
            HStack(alignment: .center, spacing: 8) {
                periodRow
                NativeUnitSwitch().padding(.trailing, 16)
            }
        }

        private var periodRow: some View {
            let name = "\(Self.months[selection].name) 2026"
            return RootPeriodRow(
                identifier: "prototype.period", items: Self.months, selection: selection,
                select: { selection = $0 }, label: Text(verbatim: "Month"), value: name, subtitle: name,
                choices: { EmptyView() })
        }

        private var hero: some View {
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: "Difference · 1–24 Sep · Estimate")
                    .font(.subheadline).foregroundStyle(Lumen.secondaryInk)
                LumenMoneyText(money: Money.ifValid("1979.03", currency: .eur), size: .hero, signed: true)
                LumenHeroCurrent(lit: 14, mood: .surplus, refill: 0).padding(.top, 12)
            }
        }

        @ToolbarContentBuilder private var toolbar: some ToolbarContent {
            ToolbarItem(placement: .topBarLeading) {
                Button {
                } label: {
                    Text(verbatim: "P").font(.subheadline.bold())
                }
                .accessibilityLabel(Text(verbatim: "Settings"))
            }
            ToolbarItemGroup(placement: .topBarTrailing) {
                Button {
                } label: {
                    Label {
                        Text(verbatim: "Hide amounts")
                    } icon: {
                        Image(systemName: "eye")
                    }
                }
                Button {
                } label: {
                    Label {
                        Text(verbatim: "More")
                    } icon: {
                        Image(systemName: "ellipsis")
                    }
                }
            }
            ToolbarSpacer(.fixed, placement: .topBarTrailing)
            ToolbarItem(placement: .topBarTrailing) {
                AddButton(destination: .overview)
            }
            if switchInTitle {
                ToolbarItem(placement: .largeTitle) {
                    HStack(alignment: .center, spacing: 8) {
                        Text(verbatim: "Overview").font(.largeTitle.bold()).accessibilityAddTraits(.isHeader)
                        Spacer(minLength: 0)
                        NativeUnitSwitch().scaleEffect(0.8, anchor: .trailing)
                    }
                }
            }
        }
    }

    private struct RootHeaderVariantShell: View {
        let variant: RootHeaderVariant
        @State private var state = ShellState(space: ShellSpace.personal(locale: .init(identifier: "en_US")))

        private static let tabs: [(name: String, symbol: String)] = [
            ("Transactions", "list.bullet"), ("Analytics", "chart.bar"),
            ("Capital", "building.columns"), ("Planning", "calendar"),
        ]

        var body: some View {
            TabView {
                Tab {
                    NavigationStack { RootHeaderVariantPage(variant: variant) }
                } label: {
                    Label {
                        Text(verbatim: "Overview")
                    } icon: {
                        Image(systemName: "square.grid.2x2")
                    }
                }
                ForEach(Self.tabs, id: \.name) { tab in
                    Tab {
                        Lumen.page.ignoresSafeArea()
                    } label: {
                        Label {
                            Text(verbatim: tab.name)
                        } icon: {
                            Image(systemName: tab.symbol)
                        }
                    }
                }
            }
            .tabViewBottomAccessory(isEnabled: variant.usesAccessory) {
                RootHeaderNotice().padding(.horizontal, 16)
            }
            .environment(state)
        }
    }

    private struct RootHeaderVariants: View {
        @State var variant: RootHeaderVariant = .current
        var showsSelector = true

        var body: some View {
            VStack(spacing: 0) {
                RootHeaderVariantShell(variant: variant)
                if showsSelector {
                    Picker(selection: $variant) {
                        ForEach(RootHeaderVariant.allCases) { Text(verbatim: $0.rawValue).tag($0) }
                    } label: {
                        Text(verbatim: "Variant")
                    }
                    .pickerStyle(.segmented)
                    .padding(.horizontal, 16).padding(.top, 8)
                }
            }
            .background(Lumen.page)
        }
    }

    #Preview("Header variants") { RootHeaderVariants() }

    #Preview("Current") { RootHeaderVariants(variant: .current, showsSelector: false) }

    #Preview("Switch in row") { RootHeaderVariants(variant: .joined, showsSelector: false) }

    #Preview("Notice at tab bar") { RootHeaderVariants(variant: .accessory, showsSelector: false) }

    #Preview("Switch in row, dark") {
        RootHeaderVariants(variant: .joined, showsSelector: false).preferredColorScheme(.dark)
    }

    #Preview("Notice at tab bar, dark") {
        RootHeaderVariants(variant: .accessory, showsSelector: false).preferredColorScheme(.dark)
    }
#endif
