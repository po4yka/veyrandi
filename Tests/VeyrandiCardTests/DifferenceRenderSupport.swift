#if os(macOS)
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
            let readings: [String]
            let lines: [VNRecognizedTextObservation]

            func contains(_ phrase: String) -> Bool {
                let expected = normalized(phrase)
                return readings.contains { normalized($0).contains(expected) }
            }

            private func normalized(_ value: String) -> String {
                value.replacingOccurrences(of: "−", with: "-").replacingOccurrences(of: "—", with: "-")
                    .replacingOccurrences(of: "–", with: "-").replacingOccurrences(of: "{", with: "€")
                    .lowercased().filter { !$0.isWhitespace }
            }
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
            if runsInVirtualMachine {
                try Test.cancel("Vision cannot load accurate text recognition in a virtual machine")
            }
            let request = VNRecognizeTextRequest()
            request.recognitionLevel = .accurate
            request.recognitionLanguages = [
                fixture.locale.language.languageCode?.identifier == "ru" ? "ru-RU" : "en-US"
            ]
            request.usesLanguageCorrection = true
            try VNImageRequestHandler(cgImage: image).perform([request])
            let lines = request.results ?? []
            let full = lines.compactMap { $0.topCandidates(1).first?.string }.joined(separator: " ")
            let cropped = try lines.map { try recognizedLine($0, in: image, languages: request.recognitionLanguages) }
                .joined(separator: " ")
            return .init(image: image, readings: [full, cropped], lines: lines)
        }

        private static let runsInVirtualMachine: Bool = {
            var guest: Int32 = 0
            var size = MemoryLayout<Int32>.size
            return sysctlbyname("kern.hv_vmm_present", &guest, &size, nil, 0) == 0 && guest == 1
        }()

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
            try VNImageRequestHandler(cgImage: pixels).perform([request])
            return (request.results ?? []).compactMap { $0.topCandidates(1).first?.string }.joined(separator: " ")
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
