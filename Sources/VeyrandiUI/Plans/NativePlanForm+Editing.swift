#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    extension NativePlanForm {
        var title: LocalizedStringKey {
            if route.original != nil { return "Edit plan" }
            if route.copy != nil, kind != .purchase { return "New plan" }
            return kind == .purchase ? "New purchase" : "New expense or event"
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
            guard let template else { return }
            name = template.name
            category = template.category
            priority = template.priority
            note = template.note ?? ""
            let plan = NativePlan(
                name: template.name, kind: template.kind, estimate: template.estimate, costs: template.costs,
                createdAt: .distantPast, updatedAt: .distantPast)
            if let fields = NativePlanPurchase(reading: plan) {
                quantity = fields.quantity
                priceUnknown = fields.price == nil
                amount = fields.price.map { NativePlanText.input($0, locale: locale) } ?? ""
                fees = fields.fees.map { NativePlanText.input($0, locale: locale) } ?? ""
                feesIncluded = fields.feesIncluded
                currency = fields.price?.currency ?? currency
            } else if let estimate = template.estimate {
                amount = NativePlanText.input(estimate, locale: locale)
                currency = estimate.currency
                priceUnknown = false
            }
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
            var before: NativePlan?
            let saved = await life.update { book in
                if let original = route.original {
                    guard let index = book.plans.firstIndex(where: { $0.id == original.id }) else {
                        throw DomainValidationError.missingReference("plan")
                    }
                    before = book.plans[index]
                    book.plans[index] = try edited(book.plans[index], name: trimmedName, at: now)
                } else {
                    book.plans.append(plan)
                }
            }
            if saved {
                route.saved?(.init(planID: route.original?.id ?? plan.id, before: before))
                dismiss()
            } else {
                error = Self.couldNotSave
            }
        }
    }
#endif
