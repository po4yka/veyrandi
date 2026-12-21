#if DEBUG
    public import SwiftUI
    import VeyrandiPresentation

    public struct ThinkingOrbGallery: View {
        public init() {}

        @State private var selected = ThinkingOrbState.working
        @State private var playing = true
        @State private var outcome: String?
        @State private var run = 0

        public var body: some View {
            NavigationStack {
                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        text("Development preview only")
                            .font(Font.allo(.subheadline)).foregroundStyle(
                                Color("ShellSecondaryLabel", bundle: .presentation))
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
                        text(state.rawValue.capitalized).tag(state)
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
                    Button(action: restart) {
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

        private func restart() {
            outcome = nil
            playing = true
            run += 1
        }

        @ViewBuilder
        private var statusExample: some View {
            if let outcome {
                text(outcome).accessibilityIdentifier("orb.outcome")
            } else {
                ThinkingOrbStatusRow(state: selected, label: statusLabel, isActive: playing) {
                    outcome = "Preview canceled"
                }
                .id(run)
                .accessibilityElement(children: .contain)
                .accessibilityIdentifier("orb.status.example")
            }
        }

        private var statusLabel: LocalizedStringResource {
            LocalizedStringResource(stringLiteral: "Processing preview")
        }

        private var patterns: some View {
            ForEach(ThinkingOrbState.allCases, id: \.self) { state in
                HStack(spacing: 20) {
                    text(state.rawValue.capitalized)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    ThinkingOrb(state: state, size: .inline, isActive: playing)
                    ThinkingOrb(state: state, size: .regular, isActive: playing)
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("orb.pattern.\(state.rawValue)")
                .id("\(state.rawValue)-\(run)")
            }
        }

        private func text(_ value: String) -> Text {
            Text(verbatim: value)
        }
    }
#endif
