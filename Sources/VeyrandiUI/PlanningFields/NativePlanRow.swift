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
        let details: [String]
        let schedule: String?
        @ViewBuilder let amount: Amount
        @Environment(\.dynamicTypeSize) private var textSize

        var body: some View {
            let isLarge = textSize.isAccessibilitySize
            let layout =
                isLarge
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
                : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 12))
            HStack(spacing: 12) {
                if !isLarge { NativeCycleMark(identity: identity, course: course, stopped: stopped) }
                layout {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(verbatim: name)
                        ForEach(isLarge ? joined : details, id: \.self) { detail in
                            Text(verbatim: detail).font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    VStack(alignment: isLarge ? .leading : .trailing, spacing: 2) {
                        amount
                        if !isLarge, let schedule {
                            Text(verbatim: schedule).font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                        }
                    }
                }
            }
            .contentShape(.rect)
        }

        private var joined: [String] {
            let facts = details + [schedule].compactMap(\.self)
            return facts.isEmpty ? [] : [facts.joined(separator: " · ")]
        }
    }
#endif
