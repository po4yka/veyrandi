#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    extension NativePlanForm {
        var title: String.LocalizationValue {
            if route.original != nil { return "Edit plan" }
            if route.copy != nil, kind != .purchase { return "New plan" }
            return kind == .purchase ? "New purchase" : "New planned expense"
        }

        var trimmedName: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }

        var currencies: [Currency] {
            var seen: Set<String> = []
            let units = (ledger.book?.units ?? []).filter { $0.metadata.state.isActive }.map(\.currency)
            return ([currency, editable?.estimate?.currency].compactMap { $0 } + units)
                .filter { seen.insert($0.code).inserted }
        }

        var liveTotal: Money? {
            guard !priceUnknown, let price = enteredMoney(amount) else { return nil }
            return NativePlanPurchase(
                quantity: quantity, price: price, fees: enteredMoney(fees), feesIncluded: feesIncluded
            ).availableTotal()
        }

        private func enteredMoney(_ text: String) -> Money? {
            let text = text.trimmingCharacters(in: .whitespaces)
            guard !text.isEmpty, let currency else { return nil }
            return LocalizedMoneyInput.money(text, currency: currency, locale: locale)
        }

        var dated: Binding<Bool> {
            Binding(
                get: { target != nil },
                set: { target = $0 ? ledger.financialDay(referenceDate) : nil })
        }

        var targetDay: Binding<Date> {
            Binding(
                get: { target.flatMap(NativeFinancialDay.display) ?? ledger.now() },
                set: { target = NativeFinancialDay.from($0) })
        }

        func apply(_ template: NativePlanTemplate?) {
            let plan = template.flatMap { NativePlanTemplates.created(from: $0, at: ledger.now()) }
            guard template == nil || plan != nil else {
                error = Self.couldNotSave
                return
            }
            let entry = NativePlanEntry(plan)
            templatePlan = plan
            name = plan?.name ?? ""
            kind = plan?.kind ?? (route.purchase ? .purchase : .other)
            target = plan?.targetDate
            category = plan?.category
            priority = plan?.priority ?? .normal
            confidence = plan?.quote.confidence
            note = plan?.note ?? ""
            quantity = entry.purchase?.quantity ?? 1
            priceUnknown = plan != nil && entry.amount == nil
            amount = entry.amount.map { NativePlanText.input($0, locale: locale) } ?? ""
            fees = entry.purchase?.fees.map { NativePlanText.input($0, locale: locale) } ?? ""
            feesIncluded = entry.purchase?.feesIncluded ?? false
            currency = entry.currency ?? ledger.book?.units.first { $0.metadata.state.isActive }?.currency
            error = nil
        }

        func money(_ text: String) throws -> Money? {
            let text = text.trimmingCharacters(in: .whitespaces)
            guard !text.isEmpty else { return nil }
            guard let currency else { throw DomainValidationError.invalidValue("plan estimate") }
            return try LocalizedMoneyInput.parse(text, currency: currency, locale: locale)
        }

        static let couldNotSave: LocalizedStringKey = "Could not save"

        func edited(_ base: NativePlan, name: String, at now: Date) throws -> NativePlan {
            var plan = base
            plan.name = name
            plan.kind = kind
            plan.targetDate = target
            plan.category = category
            plan.priority = priority
            let note = note.trimmingCharacters(in: .whitespacesAndNewlines)
            plan.note = note.isEmpty ? nil : note
            if purchaseForm {
                let price = priceUnknown ? nil : try money(amount)
                let extra = try money(fees)
                plan.costs = try NativePlanPurchase(
                    quantity: quantity, price: price, fees: extra, feesIncluded: feesIncluded
                ).costs(
                    name: name, feeName: Localizer(locale: locale)("Delivery or fees"), keeping: base.costs)
                plan.estimate = nil
                plan.quote.confidence = confidence
            } else if base.costs.isEmpty {
                plan.estimate = try money(amount)
            }
            plan.updatedAt = max(now, plan.createdAt)
            return plan
        }

        func save() async {
            guard let life else { return }
            guard let trimmedName = NativeLifeFormat.name(name) else {
                error = "Enter a name of up to 80 characters."
                return
            }
            let now = ledger.now()
            let base =
                editable
                ?? NativePlan(
                    name: trimmedName, kind: kind, status: .active,
                    wishlist: kind == .purchase ? .wanted : nil, createdAt: now, updatedAt: now)
            let plan: NativePlan
            do {
                plan = try edited(base, name: trimmedName, at: now)
            } catch {
                self.error = "Enter a valid amount."
                return
            }
            error = nil
            let basis = ledger.financialRead?.basis
            let saved = await life.update { book in
                if let original = route.original {
                    guard let index = book.plans.firstIndex(of: original) else {
                        throw DomainValidationError.conflict
                    }
                    book.plans[index] = plan
                } else {
                    book.plans.append(plan)
                }
            }
            if saved {
                if let basis { route.saved?(.init(before: route.original, saved: plan, basis: basis)) }
                dismiss()
            } else {
                error = Self.couldNotSave
            }
        }
    }
#endif
