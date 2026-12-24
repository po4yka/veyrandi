#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    extension NativePlansPage {
        func withUndo(_ route: NativePlanFormRoute) -> NativePlanFormRoute {
            var route = route
            route.saved = { undo = $0 }
            return route
        }

        var hasPlans: Bool { held?.noPlans != true && life?.book?.plans.isEmpty == false }

        var templateList: [NativePlanTemplate] { life?.book?.planTemplates ?? [] }

        var vacancy: NativePlanVacancy {
            if let held { return held }
            let check: [NativePlanRoute] = purchases == nil ? [] : [.check]
            if hasFilters {
                return .init(title: "No matching plans", id: "native.plans.empty.filtered", routes: [.back])
            }
            switch view {
            case .all:
                let none = life?.book?.plans.isEmpty != false
                return .init(
                    title: none ? "No plans yet" : "No current plans", id: "native.plans.empty",
                    routes: [.purchase, .expense] + check, noPlans: none)
            case .waiting:
                return .init(
                    title: "Nothing is waiting. Check a purchase before you buy.", id: "native.plans.empty.waiting",
                    routes: check)
            case .purchases:
                return .init(title: "No purchases yet.", id: "native.plans.empty.view", routes: [.purchase])
            case .expenses:
                return .init(title: "No expenses yet.", id: "native.plans.empty.view", routes: [.expense])
            }
        }

        func slots(_ results: [NativePlan]) -> [NativePlanSlot] {
            guard !results.isEmpty else {
                let saved = held == nil ? nil : life?.book?.plans.first { $0.id == first?.plan }
                return [.init(id: NativePlanSlot.start, plan: saved)]
            }
            return results.map {
                .init(id: $0.id == first?.plan ? NativePlanSlot.start : $0.id.uuidString, plan: $0)
            }
        }

        func path(_ plan: NativePlan?, open: [UUID: NativePurchaseWait], cash: Money?) -> some View {
            let vacancy = plan == nil ? vacancy : nil
            return NativePlanPath(
                vacancy: vacancy, routes: vacancy?.routes ?? (plan?.id == first?.plan ? first?.routes ?? [] : []),
                mark: plan.map { .init($0, waiting: open[$0.id] != nil) }, enabled: life?.isSaving == false,
                choose: choose, landed: settle
            ) {
                if let plan { row(plan, cash: cash) }
            }
        }

        func create(_ route: NativePlanRoute) -> some View {
            NativePlanPath(routes: [route], enabled: life?.isSaving == false, choose: choose) { EmptyView() }
                .nativeWriteControl()
        }

        func choose(_ route: NativePlanRoute) {
            if route != .back { hold() }
            switch route {
            case .purchase, .expense: form = .init(original: nil, purchase: route == .purchase)
            case .check: checking = true
            case .back: clear()
            }
        }

        func hold() {
            guard matches.isEmpty else { return }
            held = vacancy
            first = nil
            known = Set((life?.book?.plans ?? []).map(\.id))
        }

        func landSaved() { land(showing: true) }

        func landChecked() { land(showing: false) }

        private func land(showing: Bool) {
            guard let routes = held?.routes else { return }
            let added = (life?.book?.plans ?? []).filter { !known.contains($0.id) }.max { $0.createdAt < $1.createdAt }
            let listed = matches.first { $0.id == added?.id } ?? matches.first
            guard let plan = (showing ? added ?? listed : listed)?.id else {
                held = nil
                return
            }
            withAnimation(reduceMotion ? nil : Motion.settle(Motion.long)) {
                first = .init(plan: plan, routes: routes)
            }
        }

        func settle() {
            guard held != nil else { return }
            withAnimation(reduceMotion ? nil : Motion.settle()) {
                if !matches.contains(where: { $0.id == first?.plan }) { clear() }
                held = nil
            }
            focusedPlan = first?.plan
        }
    }

    struct NativePlanFirst {
        let plan: UUID
        let routes: [NativePlanRoute]
    }

    struct NativePlanSlot: Identifiable {
        static let start = "start"

        let id: String
        let plan: NativePlan?
    }
#endif
