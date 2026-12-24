#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeCycleMark: View {
        let identity: NativeEntityIdentity
        let course: NativeChargeCourse?
        let stopped: Bool

        var body: some View {
            ZStack {
                NativeTimeRing(
                    passed: stopped
                        ? nil : course?.cycle.map { min(1, max(0, Double($0.passed) / Double($0.whole))) })
                NativeEntityMark(identity: identity)
            }
            .frame(width: 40, height: 40)
            .accessibilityHidden(true)
        }
    }

    struct NativePlanRow<Amount: View>: View {
        let identity: NativeEntityIdentity
        let course: NativeChargeCourse?
        let stopped: Bool
        let name: String
        let state: String?
        let next: FinancialDate?
        let schedule: String?
        let today: FinancialDate?
        @ViewBuilder let amount: Amount
        @Environment(\.dynamicTypeSize) private var textSize
        @Environment(\.locale) private var locale

        var body: some View {
            HStack(spacing: 12) {
                if textSize.isAccessibilitySize {
                    large
                } else {
                    NativeCycleMark(identity: identity, course: course, stopped: stopped)
                    regular
                }
            }
            .contentShape(.rect)
        }

        private var regular: some View {
            HStack(alignment: .firstTextBaseline, spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: name)
                    if let state { fact(state) }
                    if let next { fact(NativePlanText.day(next, locale: locale)) }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                VStack(alignment: .trailing, spacing: 2) {
                    amount
                    if let schedule { fact(schedule) }
                }
            }
        }

        private var large: some View {
            VStack(alignment: .leading, spacing: 4) {
                Text(verbatim: name)
                if let state { fact(state) }
                if let schedule { fact(schedule) }
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 0) {
                        if let shortDay { Text(verbatim: shortDay + " · ") }
                        amount
                    }
                    VStack(alignment: .leading, spacing: 4) {
                        if let shortDay { Text(verbatim: shortDay) }
                        amount
                    }
                }
                .font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }

        private var shortDay: String? {
            guard let next else { return nil }
            guard next.year == today?.year, let date = NativeFinancialDay.display(next) else {
                return NativePlanText.day(next, locale: locale)
            }
            return date.formatted(.dateTime.day().month().shown(in: locale))
        }

        private func fact(_ text: String) -> some View {
            Text(verbatim: text).font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
        }
    }
#endif
