import UIKit

enum ScreenshotDifference {
    /// Counts pixels that change by more than 16 levels; smaller changes are rasterization noise.
    static func changedPixels(_ first: UIImage, _ second: UIImage) -> Int {
        let firstBytes = rgba(first)
        let secondBytes = rgba(second)
        guard firstBytes.count == secondBytes.count else { return Int.max }
        return stride(from: 0, to: firstBytes.count, by: 4).filter { index in
            (0..<3).contains { abs(Int(firstBytes[index + $0]) - Int(secondBytes[index + $0])) > 16 }
        }.count
    }

    private static func rgba(_ image: UIImage) -> [UInt8] {
        guard let source = image.cgImage else { return [] }
        var bytes = [UInt8](repeating: 0, count: source.width * source.height * 4)
        bytes.withUnsafeMutableBytes { buffer in
            let context = CGContext(
                data: buffer.baseAddress, width: source.width, height: source.height, bitsPerComponent: 8,
                bytesPerRow: source.width * 4, space: CGColorSpaceCreateDeviceRGB(),
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
            context?.draw(source, in: CGRect(x: 0, y: 0, width: source.width, height: source.height))
        }
        return bytes
    }
}
