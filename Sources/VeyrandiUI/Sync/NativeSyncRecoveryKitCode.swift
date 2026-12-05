#if canImport(CoreImage)
    import CoreGraphics
    import CoreImage
    import CoreImage.CIFilterBuiltins
    import Foundation
    import VeyrandiApplication

    extension NativeSyncRecoveryKit {
        var qrCode: CGImage? {
            let filter = CIFilter.qrCodeGenerator()
            filter.message = Data(text.utf8)
            filter.correctionLevel = "M"
            guard let output = filter.outputImage?.transformed(by: CGAffineTransform(scaleX: 8, y: 8)) else {
                return nil
            }
            return CIContext().createCGImage(output, from: output.extent)
        }
    }
#endif
