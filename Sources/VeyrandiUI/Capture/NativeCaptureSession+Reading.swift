public import Foundation
public import VeyrandiApplication
public import VeyrandiCore

extension NativeCaptureSession {
    public func readImage(_ data: Data, crop: NativeCaptureCrop, today: FinancialDate, locale: Locale) {
        start(.reading) { [services] in
            let result = try await services.recognizer.recognize(imageData: data, crop: crop)
            try Task.checkCancellation()
            self.image = data; self.imageCrop = crop
            self.unreadPages = []
            self.accept(result, name: nil)
            self.analyze(today: today, locale: locale)
        }
    }

    public func readImages(_ pages: [Data], today: FinancialDate, locale: Locale) {
        guard !pages.isEmpty else { return }
        start(.reading) { [services] in
            var texts: [String] = []
            var count = 0
            var unread: [String] = []
            var image: Data?
            for (index, page) in pages.enumerated() {
                do {
                    let result = try await services.recognizer.recognize(imageData: page, crop: .full)
                    try Task.checkCancellation()
                    if texts.isEmpty { image = page }
                    texts.append(result.text); count += result.pageCount
                } catch NativeCaptureFailure.unreadable {
                    unread.append(String(localized: "Page \(index + 1) has no readable text.", bundle: .veyrandiUI))
                }
            }
            guard !texts.isEmpty else { throw NativeCaptureFailure.unreadable }
            self.image = image; self.imageCrop = .full
            self.unreadPages = unread
            self.accept(.init(text: texts.joined(separator: "\n"), pageCount: count), name: nil)
            self.analyze(today: today, locale: locale)
        }
    }

    public func readFile(_ url: URL, today: FinancialDate, locale: Locale) {
        start(.reading) { [services] in
            do {
                let result = try await services.recognizer.read(fileAt: url)
                try Task.checkCancellation()
                self.image = nil
                self.accept(result, name: url.deletingPathExtension().lastPathComponent)
                self.analyze(today: today, locale: locale)
            } catch NativeCaptureFailure.tooLong {
                try Task.checkCancellation()
                self.failure = .documentTooLong
                self.phase = .input
            }
        }
    }

    func accept(_ document: NativeCaptureDocumentText, name: String?) {
        text = document.text; pageCount = document.pageCount; documentName = name
    }
}
