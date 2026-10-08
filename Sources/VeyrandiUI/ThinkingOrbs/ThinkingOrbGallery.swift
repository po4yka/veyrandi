#if DEBUG
    import SwiftUI

    /// Explicit synthetic examples, with no provider, persistence, or financial operation.
    public struct ThinkingOrbGallery: View {
        public init() {}

        @State private var selected = ThinkingOrbState.working
        @State private var playing = true
        @State private var outcome: LocalizedStringKey?
        @Environment(\.locale) private var locale

        public var body: some View {
            NavigationStack {
                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        text("Development preview only")
                            .font(.subheadline).foregroundStyle(.secondary)
                        controls
                        statusExample
                        Divider()
                        patterns
                    }
                    .padding()
                }
                .navigationTitle(text("Processing indicators"))
            }
        }

        private var controls: some View {
            VStack(alignment: .leading, spacing: 12) {
                Picker(selection: $selected) {
                    ForEach(ThinkingOrbState.allCases, id: \.self) { state in
                        text(LocalizedStringKey(state.rawValue.capitalized)).tag(state)
                    }
                } label: {
                    text("Pattern")
                }
                .pickerStyle(.menu)
                .accessibilityIdentifier("orb.pattern")
                HStack {
                    Button {
                        playing.toggle()
                    } label: {
                        text(playing ? "Pause" : "Play")
                    }
                    .accessibilityIdentifier("orb.playback")
                    Button {
                        outcome = nil
                    } label: {
                        text("Restart preview")
                    }
                    .accessibilityIdentifier("orb.restart")
                }
                .buttonStyle(.bordered)
                HStack {
                    Button {
                        outcome = "Preview completed"
                    } label: {
                        text("Complete preview")
                    }
                    .accessibilityIdentifier("orb.complete")
                    Button {
                        outcome = "Preview failed"
                    } label: {
                        text("Fail preview")
                    }
                    .accessibilityIdentifier("orb.fail")
                }
                .buttonStyle(.bordered)
            }
        }

        @ViewBuilder
        private var statusExample: some View {
            if let outcome {
                text(outcome).accessibilityIdentifier("orb.outcome")
            } else {
                ThinkingOrbStatusRow(state: selected, label: statusLabel, isActive: playing) {
                    outcome = "Preview canceled"
                }
            }
        }

        private var statusLabel: LocalizedStringResource {
            LocalizedStringResource(
                "Processing preview", locale: locale,
                bundle: .atURL(VeyrandiTypography.localizationBundle.bundleURL))
        }

        private var patterns: some View {
            ForEach(ThinkingOrbState.allCases, id: \.self) { state in
                HStack(spacing: 20) {
                    text(LocalizedStringKey(state.rawValue.capitalized))
                        .frame(maxWidth: .infinity, alignment: .leading)
                    ThinkingOrb(state: state, size: .inline, isActive: playing)
                    ThinkingOrb(state: state, size: .regular, isActive: playing)
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("orb.pattern.\(state.rawValue)")
            }
        }

        private func text(_ key: LocalizedStringKey) -> Text {
            Text(key, bundle: VeyrandiTypography.localizationBundle)
        }
    }
#endif
