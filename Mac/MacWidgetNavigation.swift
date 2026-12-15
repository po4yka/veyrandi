import Foundation
import VeyrandiApplication
import VeyrandiCore

extension MacLedgerWindow {
    struct WidgetTarget: Equatable {
        let space: UUID
        let link: SystemSurfaceLink
        let page: MacPage
        let plan: MacPlanKind
        let accounts: Bool
        let loaded: Bool
    }

    var widgetTarget: WidgetTarget? {
        guard let widgetLink, let basis = ledger.read?.basis else { return nil }
        return .init(
            space: basis.spaceID.rawValue, link: widgetLink, page: page, plan: planKind,
            accounts: capitalSelection.kind == .accounts, loaded: report?.request.basis == basis)
    }

    func followWidgetLink() {
        guard let target = widgetTarget else { return }
        guard let action = MacWidgetLink(target.link, space: target.space),
            !ledger.bookReadFailed, !hidden, !entering, !addingAccount, planEdit == nil
        else { widgetLink = nil; return }
        reportMonth = action.month
        if page != action.page { page = action.page; return }
        switch page {
        case .planning:
            let kind: MacPlanKind = action.budget == nil ? .payment : .budget
            if planKind != kind { planKind = kind; return }
            guard target.loaded else { return }
            planID = report?.plans.first { $0.kind == kind && $0.id == action.budget?.uuidString }?.id
            inspector = planID != nil
        case .capital:
            if !target.accounts { capitalSelection.kind = .accounts; return }
            selectedUnit = entryUnits.first(where: { $0.id.rawValue == action.account })?.id
            inspector = selectedUnit != nil
        default:
            inspector = false
        }
        widgetLink = nil
    }
}
