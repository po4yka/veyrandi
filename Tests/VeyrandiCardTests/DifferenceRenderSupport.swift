#if os(macOS)
    import CoreML
    import Foundation
    import ImageIO
    import SwiftUI
    import Testing
    import UniformTypeIdentifiers
    import VeyrandiUI
    import Vision

    @MainActor
    enum DifferenceRenderSupport {
        struct Result {
            let image: CGImage
            let text: String
            let lines: [RecognizedTextObservation]
        }

        static func render(
            _ fixture: DifferenceRenderFixture, name: String, width: CGFloat = 335
        ) async throws -> Result {
            let view = DifferenceCard(summary: fixture.summary, surface: fixture.surface) { _ in }
                .frame(width: width, alignment: .leading)
                .padding(16)
                .background(fixture.scheme == .dark ? Color.black : Color.white)
                .environment(\.locale, fixture.locale)
                .environment(\.timeZone, .gmt)
                .environment(\.colorScheme, fixture.scheme)
                .environment(\.dynamicTypeSize, fixture.dynamicType)
                .transaction { transaction in transaction.disablesAnimations = true }
            let renderer = ImageRenderer(content: view)
            renderer.scale = 3
            let image = try #require(renderer.cgImage, "ImageRenderer must produce the actual card")
            try export(image, name: name)
            let language = fixture.locale.language.languageCode?.identifier == "ru" ? "ru-RU" : "en-US"
            let languages = [Locale.Language(identifier: language)]
            let lines = try await recognize(image, languages: languages)
            var recognized: [String] = []
            for line in lines {
                recognized.append(try await recognizedLine(line, in: image, languages: languages))
            }
            let text = recognized.joined(separator: " ")
            return .init(image: image, text: text, lines: lines)
        }

        /// Fixed two-stage OCR retains full pixel resolution of each detected line.
        /// This does not substitute model text for unreadable glyphs or alter the expected amount.
        private static func recognizedLine(
            _ line: RecognizedTextObservation, in image: CGImage, languages: [Locale.Language]
        ) async throws -> String {
            let box = line.boundingBox.cgRect
            let bounds = CGRect(x: 0, y: 0, width: image.width, height: image.height)
            let rect = CGRect(
                x: box.minX * CGFloat(image.width), y: (1 - box.maxY) * CGFloat(image.height),
                width: box.width * CGFloat(image.width), height: box.height * CGFloat(image.height)
            )
            .insetBy(dx: -12, dy: -12).intersection(bounds).integral
            let pixels = try #require(image.cropping(to: rect))
            let lines = try await recognize(pixels, languages: languages)
            return lines.compactMap { $0.topCandidates(1).first?.string }.joined(separator: " ")
        }

        private static func recognize(
            _ image: CGImage, languages: [Locale.Language]
        ) async throws -> [RecognizedTextObservation] {
            var request = RecognizeTextRequest(.revision3)
            request.recognitionLevel = .accurate
            request.recognitionLanguages = languages
            request.usesLanguageCorrection = true
            request.automaticallyDetectsLanguage = false
            request.minimumTextHeightFraction = 0
            request.customWords = []
            request.regionOfInterest = .fullImage
            let stages = request.supportedComputeStageDevices
            try #require(!stages.isEmpty, "Text recognition must report supported compute stages")
            for (stage, devices) in stages {
                let cpus = devices.filter { if case .cpu = $0 { true } else { false } }
                let cpu = try #require(
                    cpus.count == 1 ? cpus.first : nil,
                    "Text recognition must support exactly one CPU for \(stage)")
                request.setComputeDevice(cpu, for: stage)
                try #require(request.computeDevice(for: stage) == cpu, "Text recognition must retain the selected CPU")
            }
            return try await request.perform(on: image, orientation: .up)
        }

        /// Normalize OCR spacing and equivalent minus glyphs; retain every digit, decimal separator, word and sign.
        static func normalized(_ value: String) -> String {
            value.replacingOccurrences(of: "−", with: "-").replacingOccurrences(of: "—", with: "-")
                .replacingOccurrences(of: "–", with: "-").lowercased().filter { !$0.isWhitespace }
        }

        private static func export(_ image: CGImage, name: String) throws {
            guard let directory = ProcessInfo.processInfo.environment["VEYRANDI_CARD_RENDER_DIRECTORY"] else { return }
            let folder = URL(fileURLWithPath: directory, isDirectory: true)
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            let destination = try #require(
                CGImageDestinationCreateWithURL(
                    folder.appendingPathComponent(name + ".png") as CFURL, UTType.png.identifier as CFString, 1, nil))
            CGImageDestinationAddImage(destination, image, nil)
            #expect(CGImageDestinationFinalize(destination))
        }
    }
#endif
