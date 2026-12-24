#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativePlanVacancy {
        let title: LocalizedStringKey
        let id: String
        let routes: [NativePlanRoute]
        var noPlans = false
    }

    private enum NativePlanPlace: Hashable {
        case title, plan
        case route(NativePlanRoute)
    }

    private struct NativePlanSize: Equatable, Sendable {
        let height: CGFloat
        let saved: Bool
    }

    private struct NativePlanFold: ViewModifier, Animatable {
        var height: CGFloat?

        var animatableData: CGFloat {
            get { height ?? 0 }
            set { if height != nil { height = newValue } }
        }

        func body(content: Content) -> some View { content.frame(height: height, alignment: .top) }
    }

    private struct NativePlanPlaceKey: PreferenceKey {
        static var defaultValue: [NativePlanPlace: Anchor<CGPoint>] { [:] }

        static func reduce(
            value: inout [NativePlanPlace: Anchor<CGPoint>], nextValue: () -> [NativePlanPlace: Anchor<CGPoint>]
        ) {
            value.merge(nextValue()) { _, last in last }
        }
    }

    extension View {
        fileprivate func planPlace(_ place: NativePlanPlace) -> some View {
            anchorPreference(key: NativePlanPlaceKey.self, value: .leading) { [place: $0] }
        }
    }

    struct NativePlanPath<Row: View>: View {
        var vacancy: NativePlanVacancy?
        let routes: [NativePlanRoute]
        var mark: NativePlanMark?
        var enabled = true
        let choose: (NativePlanRoute) -> Void
        var landed: () -> Void = {}
        @ViewBuilder let row: Row
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.dynamicTypeSize) private var textSize
        @Environment(\.locale) private var locale
        @Environment(\.nativeBookWritable) private var writable
        @ScaledMetric(relativeTo: .body) private var markWidth = NativePlanThreadFigure.row
        @State private var height: CGFloat?

        private var offered: [NativePlanRoute] { routes.filter { writable || !$0.creates } }

        private var threads: [NativePlanRoute] {
            guard let mark else { return offered }
            guard !textSize.isAccessibilitySize else { return [] }
            return NativePlanRoute.allCases.filter { $0 == mark.route || offered.contains($0) }
        }

        private var width: CGFloat {
            if textSize.isAccessibilitySize { return mark == nil ? 64 : 0 }
            return mark == nil ? 84 : markWidth
        }

        private var arrival: AnyTransition {
            reduceMotion ? .identity : .opacity.animation(Motion.fade.delay(Motion.seconds(Motion.short)))
        }

        private var departure: AnyTransition {
            reduceMotion ? .identity : .opacity.animation(Motion.settle(Motion.fast))
        }

        var body: some View {
            let saved = mark != nil
            VStack(alignment: .leading, spacing: 0) {
                if saved {
                    row.padding(.leading, width == 0 ? 0 : width + 12)
                        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                        .planPlace(.plan)
                        .transition(arrival)
                } else {
                    if let vacancy {
                        Text.shell(vacancy.title)
                            .accessibilityIdentifier(vacancy.id)
                            .padding(.leading, offered.isEmpty ? 0 : 20)
                            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                            .planPlace(.title)
                            .transition(departure)
                    }
                    ForEach(offered, id: \.self) { route in
                        button(route).planPlace(.route(route))
                            .transition(departure)
                    }
                }
            }
            .backgroundPreferenceValue(NativePlanPlaceKey.self) { places in
                GeometryReader { proxy in drawing(places.mapValues { proxy[$0].y }) }
            }
            .fixedSize(horizontal: false, vertical: true)
            .onGeometryChange(for: NativePlanSize.self) { proxy in
                NativePlanSize(height: proxy.size.height, saved: saved)
            } action: { size in
                fold(size)
            }
            .modifier(NativePlanFold(height: folds ? height : nil))
        }

        private var folds: Bool { vacancy != nil || (mark != nil && !routes.isEmpty) }

        private func fold(_ size: NativePlanSize) {
            guard folds else { return }
            withAnimation(height == nil || reduceMotion ? nil : Motion.settle(Motion.long)) {
                height = size.height
            } completion: {
                if size.saved { landed() }
            }
        }

        private func drawing(_ places: [NativePlanPlace: CGFloat]) -> some View {
            ForEach(threads, id: \.self) { route in
                let end = places[.plan] ?? places[.route(route)] ?? 0
                let away = mark != nil && mark?.route != route
                NativePlanThread(
                    route: route, origin: places[.plan] ?? places[.title] ?? end, end: end, width: max(width, 1),
                    reach: away ? 0 : 1, settled: mark == nil ? 0 : 1, lit: mark?.lit ?? 1,
                    filled: mark?.filled ?? false, stencil: mark?.stencil ?? false
                )
                .opacity(enabled || mark != nil ? 1 : 0.4)
                .id(reduceMotion && mark != nil)
                .transition(.opacity.animation(Motion.settle(Motion.reduced)))
            }
        }

        private func button(_ route: NativePlanRoute) -> some View {
            Button {
                choose(route)
            } label: {
                VStack(alignment: .leading, spacing: 4) {
                    title(route).foregroundStyle(enabled ? AnyShapeStyle(.tint) : AnyShapeStyle(.tertiary))
                    if route == .expense, vacancy != nil {
                        Text(verbatim: kinds).font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                    }
                }
                .padding(.leading, width + 12)
                .padding(.vertical, 8)
                .frame(maxWidth: .infinity, minHeight: vacancy == nil ? 44 : 60, alignment: .leading)
                .contentShape(.rect)
            }
            .buttonStyle(.lumenRowPress)
            .disabled(!enabled && route.creates)
            .accessibilityIdentifier(identifier(route))
        }

        private var kinds: String {
            let localizer = Localizer(locale: locale)
            return NativePlanText.expenseKinds.filter { $0 != .other }
                .map { localizer(String.LocalizationValue(NativePlanText.kind($0))) }
                .joined(separator: " · ")
        }

        private func title(_ route: NativePlanRoute) -> Text {
            switch route {
            case .purchase: Text.shell("New purchase")
            case .expense: Text.shell("New planned expense")
            case .check: Text.shell("Check a purchase")
            case .back: Text.shell("Clear filters")
            }
        }

        private func identifier(_ route: NativePlanRoute) -> String {
            switch route {
            case .purchase: "native.plans.new.purchase"
            case .expense: "native.plans.new.expense"
            case .check: "native.plans.checkEmpty"
            case .back: "native.plans.clear"
            }
        }
    }
#endif
