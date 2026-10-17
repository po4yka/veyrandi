import CoreGraphics
import CoreImage
import CoreImage.CIFilterBuiltins

/// Test-only mask geometry, not a complete inventory of semantic ink. Measure the entire original raster.
enum ShellSymbolPixels {
    static func mask(in image: CGImage) -> CGImage? {
        let input = CIImage(cgImage: image)
        let grayscale = CIFilter.colorControls()
        grayscale.inputImage = input
        grayscale.saturation = 0
        grayscale.brightness = 0
        grayscale.contrast = 1
        guard let gray = grayscale.outputImage, gray.extent == input.extent else { return nil }
        // The native histogram classified exact-white two-color rasters entirely black.
        // Move only the mask input below the upper endpoint, preserving source pixels and alpha.
        let scale: CGFloat = 255.0 / 256.0
        let matrix = CIFilter.colorMatrix()
        matrix.inputImage = gray
        matrix.rVector = CIVector(x: scale, y: 0, z: 0, w: 0)
        matrix.gVector = CIVector(x: 0, y: scale, z: 0, w: 0)
        matrix.bVector = CIVector(x: 0, y: 0, z: scale, w: 0)
        matrix.aVector = CIVector(x: 0, y: 0, z: 0, w: 1)
        matrix.biasVector = CIVector(x: 0, y: 0, z: 0, w: 0)
        guard let histogramInput = matrix.outputImage, histogramInput.extent == input.extent else { return nil }
        let threshold = CIFilter.colorThresholdOtsu()
        threshold.inputImage = histogramInput
        guard let output = threshold.outputImage, output.extent == input.extent,
            let mask = CIContext().createCGImage(output, from: input.extent),
            mask.width == image.width, mask.height == image.height
        else { return nil }
        return mask
    }
}
