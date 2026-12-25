#if os(iOS)
    import Foundation
    import SwiftUI

    struct NativeCatalogReviewActions: View {
        let submission: NativeCorrectionSubmission?
        let now: @Sendable () -> Date
        var onEdit: () -> Void = {}

        var body: some View {
            if let submission {
                Button {
                    Task {
                        if submission.retentionFailed {
                            _ = await submission.retryRetention()
                        } else {
                            await submission.submit(at: now())
                        }
                    }
                } label: {
                    Text.shell(submission.retentionFailed ? "Retry review" : "Save")
                }
                .buttonStyle(.actionCapsule)
                .disabled(submission.isSubmitting || submission.failure == .conflict)
                .accessibilityIdentifier("native.catalog.save")
                Button {
                    Task { if await submission.reviewAgain() { onEdit() } }
                } label: {
                    Text.shell("Keep editing")
                }
                .buttonStyle(.actionCapsule)
                .disabled(submission.isSubmitting || submission.failure == .unknownOutcome)
            }
        }
    }
#endif
