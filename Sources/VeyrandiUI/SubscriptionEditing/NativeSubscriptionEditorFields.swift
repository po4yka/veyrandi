#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeSubscriptionEditorFields: View {
        @Binding var fields: NativeSubscriptionFields
        @Binding var drafts: NativeCurrencyDraft<(String, String, String)>
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        let focus: FocusState<String?>.Binding
        let now: Date
        let invalid: Bool
        @State private var advanced = false
        @State private var priceOptions = false
        @State private var typed: Set<String> = []

        var body: some View {
            Group { content }
                .onChange(of: invalid) {
                    guard invalid, fields.currency != nil,
                        !fields.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                    else { return }
                    if fields.chargeIsValid(locale: locale) {
                        advanced = true
                    } else if fields.priceVaries {
                        priceOptions = true
                    }
                }
                .onChange(of: focus.wrappedValue) { _, _ in typed.removeAll() }
                .onChange(of: hidden) {
                    focus.wrappedValue = nil; typed.removeAll()
                }
        }

        private func changeCurrency(_ code: String?) {
            let next = code.flatMap(Currency.init(supportedCode:))
            guard fields.currency != next else { return }
            focus.wrappedValue = nil
            typed.removeAll()
            (fields.amount, fields.lowest, fields.highest) = drafts.change(
                from: fields.currency, to: next, current: (fields.amount, fields.lowest, fields.highest),
                empty: ("", "", ""))
            fields.currency = next
        }

        @ViewBuilder private var content: some View {
            Section {
                field("Name", text: $fields.name, id: "native.subscription.name")
                Picker(
                    selection: Binding<String?>(
                        get: { fields.currency?.code },
                        set: changeCurrency)
                ) {
                    Text.shell("Choose currency").tag(Optional<String>.none)
                    NativeCurrencyOptions(identifier: "native.subscription.currency")
                } label: {
                    Text.shell("Charge currency")
                }
                .accessibilityIdentifier("native.subscription.currency")
                if !fields.unknownCharge {
                    field("Charge amount", text: $fields.amount, id: "native.subscription.amount", money: true)
                        .contentTransition(.opacity)
                        .animation(reduceMotion || hidden ? nil : Motion.settle(Motion.fast), value: fields.currency)
                }
                DisclosureGroup(isExpanded: $priceOptions) {
                    Toggle(isOn: $fields.unknownCharge) { Text.shell("Charge amount is unknown") }
                        .accessibilityIdentifier("native.subscription.unknown")
                    if !fields.unknownCharge {
                        Toggle(isOn: $fields.priceVaries) { Text.shell("Price varies") }
                            .accessibilityIdentifier("native.subscription.varies")
                        if fields.priceVaries {
                            field("Lowest", text: $fields.lowest, id: "native.subscription.lowest", money: true)
                            field("Highest", text: $fields.highest, id: "native.subscription.highest", money: true)
                            Text.shell("Renewals show the charge amount as an estimate.").font(.footnote)
                                .foregroundStyle(Lumen.secondaryInk)
                        }
                    }
                } label: {
                    Text.shell(
                        fields.unknownCharge
                            ? "Charge amount is unknown" : fields.priceVaries ? "Price varies" : "Price options")
                }
                Text.shell("Forecasts and declared access do not record a payment.").font(.footnote).foregroundStyle(
                    Lumen.secondaryInk)
            }
            Section {
                termFields
                Picker(selection: $fields.cycle) {
                    ForEach(SubscriptionCycle.allCases, id: \.self) {
                        Text.shell(LocalizedStringKey($0.rawValue)).tag($0)
                    }
                } label: {
                    Text.shell("Cycle unit")
                }
                .accessibilityIdentifier("native.subscription.cycle")
                scheduleDays
                scheduleOptions
                if !hidden {
                    NativeScheduleLine(points: fields.schedulePreview(locale: locale, at: now))
                }
                if fields.original != nil {
                    Text.shell("Earlier dated terms remain in history.").font(.footnote).foregroundStyle(
                        Lumen.secondaryInk)
                }
            } header: {
                Text.shell("Renewal schedule")
            }
            if fields.original == nil { access }
        }
    }

    extension NativeSubscriptionEditorFields {
        private var scheduleOptions: some View {
            DisclosureGroup(isExpanded: $advanced) {
                date("Anchor date", path: \.anchor, id: "native.subscription.anchor")
                if fields.original == nil {
                    date("Horizon end", path: \.horizonEnd, id: "native.subscription.horizon")
                }
                Toggle(isOn: $fields.fixedTerm) { Text.shell("Fixed term") }
                    .accessibilityIdentifier("native.subscription.fixedTerm")
                if fields.fixedTerm { date("Terms end", path: \.end, id: "native.subscription.end") }
                Stepper(value: $fields.interval, in: 1...1000) {
                    LabeledContent {
                        Text(fields.interval, format: .number).foregroundStyle(Lumen.secondaryInk)
                    } label: {
                        Text.shell("Interval")
                    }
                }
                .accessibilityIdentifier("native.subscription.interval")
                if (fields.cycle == .monthly || fields.cycle == .yearly) && fields.scheduleDay > 28 {
                    Picker(selection: $fields.missingDay) {
                        Text.shell("Last valid day").tag(MissingDayPolicy.lastValidDay)
                        Text.shell("Skip missing day").tag(MissingDayPolicy.skip)
                    } label: {
                        Text.shell("Missing day")
                    }
                }
                Picker(selection: $fields.timeZoneIdentifier) {
                    ForEach(TimeZone.knownTimeZoneIdentifiers, id: \.self) { zone in
                        Text(verbatim: zone).tag(zone)
                    }
                    if !TimeZone.knownTimeZoneIdentifiers.contains(fields.timeZoneIdentifier) {
                        Text(verbatim: fields.timeZoneIdentifier).tag(fields.timeZoneIdentifier)
                    }
                } label: {
                    Text.shell("Time zone")
                }
                .pickerStyle(.navigationLink)
                .accessibilityIdentifier("native.subscription.timezone")
            } label: {
                Text.shell("Schedule options")
            }
        }

        @ViewBuilder private var termFields: some View {
            if fields.original != nil, !fields.reactivating {
                Picker(selection: $fields.applyFrom) {
                    Text.shell("Next charge").tag(NativeSubscriptionApplyFrom.nextCharge)
                    Text.shell("Today").tag(NativeSubscriptionApplyFrom.today)
                    Text.shell("On a date").tag(NativeSubscriptionApplyFrom.date)
                } label: {
                    Text.shell("Apply from")
                }
                .accessibilityIdentifier("native.subscription.applyFrom")
                if fields.applyFrom == .date {
                    date("Date", path: \.start, id: "native.subscription.start")
                }
            } else {
                date("Apply from", path: \.start, id: "native.subscription.start")
            }
        }
        private var scheduleDays: some View {
            Group {
                if fields.cycle == .monthly || fields.cycle == .yearly {
                    Stepper(value: $fields.scheduleDay, in: 1...31) {
                        LabeledContent {
                            Text(fields.scheduleDay, format: .number).foregroundStyle(Lumen.secondaryInk)
                        } label: {
                            Text.shell("Day of month")
                        }
                    }
                }
                if fields.cycle == .yearly {
                    Stepper(value: $fields.scheduleMonth, in: 1...12) {
                        LabeledContent {
                            Text(fields.scheduleMonth, format: .number).foregroundStyle(Lumen.secondaryInk)
                        } label: {
                            Text.shell("Month")
                        }
                    }
                }
                if fields.cycle == .weekly {
                    ForEach(1...7, id: \.self) { day in
                        Toggle(
                            isOn: Binding(
                                get: { fields.weekdays.contains(day) },
                                set: { selected in
                                    if selected { fields.weekdays.insert(day) } else { fields.weekdays.remove(day) }
                                })
                        ) { Text(verbatim: weekday(day)) }
                    }
                }
            }
        }
        private var access: some View {
            Section {
                Picker(selection: $fields.accessKind) {
                    Text.shell("No declared access interval").tag(Optional<ServiceIntervalKind>.none)
                    Text.shell("Trial").tag(Optional(ServiceIntervalKind.trial))
                    Text.shell("Prepaid").tag(Optional(ServiceIntervalKind.prepaid))
                    Text.shell("Active").tag(Optional(ServiceIntervalKind.active))
                    Text.shell("Grace").tag(Optional(ServiceIntervalKind.grace))
                } label: {
                    Text.shell("Declared access")
                }
                if fields.accessKind != nil {
                    date("Access starts", path: \.accessStart, id: "native.subscription.access.start")
                    date("Access ends", path: \.accessEnd, id: "native.subscription.access.end")
                }
                Text.shell("Declared access is a service fact, not proof of payment.").font(.footnote).foregroundStyle(
                    Lumen.secondaryInk)
            }
        }
        private func date(
            _ label: LocalizedStringKey, path: WritableKeyPath<NativeSubscriptionFields, FinancialDate>, id: String
        ) -> some View {
            DatePicker(
                selection: Binding(
                    get: { NativeFinancialDay.display(fields[keyPath: path]) ?? now },
                    set: {
                        if let day = NativeFinancialDay.from($0) { fields[keyPath: path] = day }
                    }), displayedComponents: .date
            ) { Text.shell(label) }.accessibilityIdentifier(id)
        }
        private func field(
            _ label: LocalizedStringKey, text: Binding<String>, id: String, money: Bool = false
        ) -> some View {
            LabeledContent {
                TextField(
                    text: Binding(
                        get: { hidden && !(focus.wrappedValue == id && typed.contains(id)) ? "" : text.wrappedValue },
                        set: {
                            guard !hidden || focus.wrappedValue == id else { return }
                            text.wrappedValue = $0; typed.insert(id)
                        })
                ) {
                    Text.shell(hidden ? "Hidden value; enter a replacement" : "Enter value").foregroundStyle(
                        Lumen.secondaryInk)
                }
                .keyboardType(money ? .numbersAndPunctuation : .default).focused(focus, equals: id)
                .accessibilityIdentifier(id)
            } label: {
                Text.shell(label).fixedSize(horizontal: false, vertical: true)
            }
        }
        private func weekday(_ day: Int) -> String {
            var calendar = Calendar(identifier: .gregorian); calendar.locale = locale
            return calendar.weekdaySymbols[day % 7]
        }
    }
#endif
