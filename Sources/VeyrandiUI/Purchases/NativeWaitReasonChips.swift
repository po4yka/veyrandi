#if os(iOS)
    import SwiftUI
    import VeyrandiApplication

    struct NativeWaitReasonChips: View {
        @Binding var selection: Set<NativeWaitReason>

        var body: some View {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 120), spacing: 8, alignment: .leading)], spacing: 8) {
                Group {
                    ForEach(NativeWaitReason.allCases, id: \.self) { reason in
                        Toggle(isOn: binding(reason)) { Text.shell(title(reason)) }
                            .toggleStyle(ShellChipToggleStyle())
                            .buttonBorderShape(.capsule)
                            .accessibilityIdentifier("native.purchases.reason.\(reason.rawValue)")
                    }
                }
            }
        }

        private func binding(_ reason: NativeWaitReason) -> Binding<Bool> {
            Binding(
                get: { selection.contains(reason) },
                set: { if $0 { selection.insert(reason) } else { selection.remove(reason) } })
        }

        private func title(_ reason: NativeWaitReason) -> LocalizedStringKey {
            switch reason {
            case .need: "Need"
            case .replacement: "Replacement"
            case .gift: "Gift"
            case .sale: "On sale"
            case .want: "Want"
            }
        }
    }
#endif
