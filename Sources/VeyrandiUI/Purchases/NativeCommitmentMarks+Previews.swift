#if os(iOS) && DEBUG
    import SwiftUI

    private struct CommitmentMarksPreview: View {
        @State private var kind: NativeCommitmentKind?

        var body: some View {
            LumenList {
                Section {
                    NativeCommitmentKindTiles(selection: kind, identifier: "preview.kind") { kind = $0 }
                }
                Section {
                    NativeCommitmentGauge(shares: .init(spent: 0.4, forecast: 0.4), color: .orange)
                    NativeCommitmentGauge(shares: .init(spent: 0.4, forecast: 0.7), color: .orange)
                    NativeCommitmentGauge(shares: .init(spent: 1, forecast: 1, limit: 0.75, next: 0.75), color: .orange)
                    NativeCommitmentGauge(shares: .init(spent: 0.5, forecast: 0.5, limit: 0.6, next: 1), color: .orange)
                    NativeCommitmentGauge(shares: .empty, color: .orange)
                }
                Section {
                    NativeCommitmentWaitTrack(days: 14)
                    NativeCommitmentWaitTrack(days: 14, waiting: [0.6, 0.2])
                    NativeCommitmentWaitTrack(days: 14, next: 7, waiting: [0.3])
                    NativeCommitmentWaitTrack(days: 365, waiting: [0.5])
                }
                Section {
                    NativeCommitmentDelayRuler(front: 0)
                    NativeCommitmentDelayRuler(front: 0.5)
                    NativeCommitmentDelayRuler(front: 1, elapsed: 0.35)
                }
            }
        }
    }

    #Preview("Marks") { CommitmentMarksPreview() }

    #Preview("Marks, dark") { CommitmentMarksPreview().preferredColorScheme(.dark) }

    #Preview("Marks, right to left") { CommitmentMarksPreview().environment(\.layoutDirection, .rightToLeft) }
#endif
