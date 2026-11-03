public import SwiftUI
public import VeyrandiApplication

extension EnvironmentValues {
    /// The attachments of the open book, or nil when no book is open.
    @Entry public var nativeAttachmentStore: (any NativeAttachmentStore)?
    /// A book is open, but its attachment store could not be opened.
    @Entry public var nativeAttachmentsUnavailable = false
}

extension View {
    public func nativeAttachments(_ store: (any NativeAttachmentStore)?, unavailable: Bool = false) -> some View {
        environment(\.nativeAttachmentStore, store).environment(\.nativeAttachmentsUnavailable, unavailable)
    }
}
