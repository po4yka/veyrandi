#if os(macOS)
    import CoreGraphics
    import Foundation
    import SwiftUI

    struct PresentationRender: Equatable {
        let width: Int
        let height: Int
        let pixels: [UInt8]

        @MainActor init(_ view: some View) throws {
            let renderer = ImageRenderer(content: view.transaction { $0.disablesAnimations = true })
            renderer.scale = 1
            guard let image = renderer.cgImage else { throw PresentationRenderError.noImage }
            width = image.width
            height = image.height
            var pixels = [UInt8](repeating: 0, count: width * height * 4)
            guard let space = CGColorSpace(name: CGColorSpace.sRGB) else { throw PresentationRenderError.noImage }
            let drawn = pixels.withUnsafeMutableBytes { buffer -> Bool in
                guard
                    let context = CGContext(
                        data: buffer.baseAddress, width: image.width, height: image.height, bitsPerComponent: 8,
                        bytesPerRow: image.width * 4, space: space,
                        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
                else { return false }
                context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
                return true
            }
            guard drawn else { throw PresentationRenderError.noImage }
            self.pixels = pixels
        }

        func alpha(column: Int, row: Int) -> UInt8 { pixels[(row * width + column) * 4 + 3] }

        func color(column: Int, row: Int) -> [UInt8] {
            let start = (row * width + column) * 4
            return Array(pixels[start..<start + 4])
        }
    }

    enum PresentationRenderError: Error {
        case noImage
    }
#endif
