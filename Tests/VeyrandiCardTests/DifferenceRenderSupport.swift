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
            let lines: [VNRecognizedTextObservation]
        }

        static func render(_ fixture: DifferenceRenderFixture, name: String, width: CGFloat = 335) throws -> Result {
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
            let request = VNRecognizeTextRequest()
            request.recognitionLevel = .accurate
            request.recognitionLanguages = [
                fixture.locale.language.languageCode?.identifier == "ru" ? "ru-RU" : "en-US"
            ]
            request.usesLanguageCorrection = true
            try useCPU(for: request)
            try VNImageRequestHandler(cgImage: image).perform([request])
            let lines = request.results ?? []
            let text = try lines.map { try recognizedLine($0, in: image, languages: request.recognitionLanguages) }
                .joined(separator: " ")
            return .init(image: image, text: text, lines: lines)
        }

        /// Fixed two-stage OCR retains full pixel resolution of each detected line.
        /// This does not substitute model text for unreadable glyphs or alter the expected amount.
        private static func recognizedLine(
            _ line: VNRecognizedTextObservation, in image: CGImage, languages: [String]
        ) throws -> String {
            let box = line.boundingBox
            let bounds = CGRect(x: 0, y: 0, width: image.width, height: image.height)
            let rect = CGRect(
                x: box.minX * CGFloat(image.width), y: (1 - box.maxY) * CGFloat(image.height),
                width: box.width * CGFloat(image.width), height: box.height * CGFloat(image.height)
            )
            .insetBy(dx: -12, dy: -12).intersection(bounds).integral
            let pixels = try #require(image.cropping(to: rect))
            let request = VNRecognizeTextRequest()
            request.recognitionLevel = .accurate
            request.recognitionLanguages = languages
            request.usesLanguageCorrection = true
            try useCPU(for: request)
            try VNImageRequestHandler(cgImage: pixels).perform([request])
            return (request.results ?? []).compactMap { $0.topCandidates(1).first?.string }.joined(separator: " ")
        }

        private static func useCPU(for request: VNRequest) throws {
            let stages = try request.supportedComputeStageDevices
            try #require(!stages.isEmpty, "Vision must advertise OCR compute stages")
            for (stage, devices) in stages {
                let cpu = try #require(
                    devices.first { device in
                        if case MLComputeDevice.cpu = device { true } else { false }
                    }, "Each OCR compute stage must support CPU execution")
                request.setComputeDevice(cpu, for: stage)
            }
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
