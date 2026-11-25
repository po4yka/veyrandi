public import SwiftUI
public import VeyrandiApplication

extension EnvironmentValues {
    @Entry public var nativeAttachmentStore: (any NativeAttachmentStore)?
    @Entry public var nativeAttachmentsUnavailable = false
}

extension View {
    public func nativeAttachments(_ store: (any NativeAttachmentStore)?, unavailable: Bool = false) -> some View {
        environment(\.nativeAttachmentStore, store).environment(\.nativeAttachmentsUnavailable, unavailable)
    }
}
