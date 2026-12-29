#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeAveragePaySection: View {
        let pay: NativeAveragePay?
        let today: FinancialDate?
        @Environment(\.locale) private var locale

        var body: some View {
            Section {
                if let pay {
                    LabeledContent {
                        Text(verbatim: Localizer(locale: locale).wholeMoney(pay.money)).monospacedDigit()
                    } label: {
                        switch pay.source {
                        case .oecd: Text.shell("Average pay a year")
                        case .geostat: Text.shell("Average pay a month")
                        }
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityIdentifier("native.longevity.averagePay")
                } else {
                    LabeledContent {
                        Text.shell("Not available: No approved data covers this country")
                    } label: {
                        Text.shell("Average pay")
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityIdentifier("native.longevity.averagePay.unavailable")
                }
            } footer: {
                if let pay {
                    VStack(alignment: .leading, spacing: 4) {
                        if let today, pay.isOld(in: today.year) {
                            Text.shell("This data is more than three years old.")
                        }
                        source(pay).accessibilityIdentifier("native.longevity.averagePay.source")
                    }
                }
            }
        }

        private func source(_ pay: NativeAveragePay) -> Text {
            let year = pay.year.formatted(.number.grouping(.never).locale(locale))
            return switch pay.source {
            case .oecd: Text.shell("OECD, \(year). Full-time work, before tax.")
            case .geostat: Text.shell("Geostat, \(year). All employees.")
            }
        }
    }
#endif
