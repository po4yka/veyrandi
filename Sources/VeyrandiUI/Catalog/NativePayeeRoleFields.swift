#if os(iOS)
    import SwiftUI
    import VeyrandiCore

    struct NativePayeeRoleFields: View {
        @Binding var roles: Set<CounterpartyRole>
        var body: some View {
            Section {
                ForEach(CounterpartyRole.allCases, id: \.self) { role in
                    Toggle(
                        isOn: .init(
                            get: { roles.contains(role) },
                            set: { enabled in
                                if enabled { roles.insert(role) } else { roles.remove(role) }
                            })
                    ) { Text.shell(role.nativeRoleTitle) }
                }
            } header: {
                Text.shell("Roles")
            }
        }
    }

    extension CounterpartyRole {
        var nativeRoleTitle: LocalizedStringKey {
            switch self {
            case .merchant: "Merchant"
            case .recipient: "Recipient"
            case .person: "Person"
            case .client: "Client"
            }
        }
    }
#endif
