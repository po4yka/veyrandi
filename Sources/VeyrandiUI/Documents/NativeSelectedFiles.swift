#if os(iOS)
    public import SwiftUI
    public import VeyrandiApplication

    extension EnvironmentValues {
        @Entry public var nativeSelectedFiles: (any NativeSelectedFileReading & NativeSpreadsheetFiles)?
    }
#endif
