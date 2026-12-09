#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeCurrencyOptions: View {
        let identifier: String
        private let common = ["EUR", "GEL", "RUB", "USD"]

        var body: some View {
            Section {
                rows(common)
            } header: {
                Text.shell("Common currencies")
            }
            Section {
                rows(Currency.supportedCodes.filter { !common.contains($0) })
            } header: {
                Text.shell("All currencies")
            }
        }

        private func rows(_ codes: [String]) -> some View {
            ForEach(codes, id: \.self) { code in
                Text(verbatim: code).tag(Optional(code))
                    .accessibilityIdentifier("\(identifier).\(code)")
            }
        }
    }
#endif
