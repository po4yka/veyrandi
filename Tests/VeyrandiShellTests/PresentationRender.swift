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
            var bitmap: CGContext?
            renderer.render { size, draw in
                let width = Int(ceil(size.width)), height = Int(ceil(size.height))
                guard let space = CGColorSpace(name: CGColorSpace.sRGB),
                    let context = CGContext(
                        data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4,
                        space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
                else { return }
                context.clear(CGRect(x: 0, y: 0, width: width, height: height))
                draw(context)
                bitmap = context
            }
            guard let bitmap, let bytes = bitmap.data else { throw PresentationRenderError.noImage }
            width = bitmap.width
            height = bitmap.height
            pixels = withExtendedLifetime(bitmap) { context in
                Array(UnsafeRawBufferPointer(start: bytes, count: context.bytesPerRow * context.height))
            }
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
