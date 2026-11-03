public import SwiftUI
public import VeyrandiApplication

extension EnvironmentValues {
    /// The attachments of the open book, or nil when no book is open.
    @Entry public var nativeAttachmentStore: (any NativeAttachmentStore)?
}

extension View {
    public func nativeAttachments(_ store: (any NativeAttachmentStore)?) -> some View {
        environment(\.nativeAttachmentStore, store)
    }
}
