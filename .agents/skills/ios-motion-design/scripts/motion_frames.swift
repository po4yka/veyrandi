// Extracts frames from a Simulator recording and writes one contact sheet.
// Usage: swift .agents/skills/ios-motion-design/scripts/motion_frames.swift <video> <output-dir>
//        [--fps N] [--from SECONDS] [--to SECONDS] [--columns N]
// Output: frame-NNNN-t<seconds>.png for each frame, and sheet.png (frames in reading order, time below each).
// Exit codes: 0 done, 2 invalid usage, 3 file missing, 4 no video track, 5 output directory error, 6 extraction error.
// SPDX-License-Identifier: PolyForm-Noncommercial-1.0.0

import AVFoundation
import CoreGraphics
import CoreText
import Foundation
import ImageIO
import UniformTypeIdentifiers

let usage = """
    Usage: swift motion_frames.swift <video> <output-dir> [--fps N] [--from SECONDS] [--to SECONDS] [--columns N]
      --fps N         frames per second to extract (default 10)
      --from SECONDS  start time (default 0)
      --to SECONDS    end time (default: the end of the video)
      --columns N     frames per row in sheet.png (default 5)
    One run writes at most 60 frames. For a long recording, select a range with --from and --to.
    """

func fail(_ code: Int32, _ message: String) -> Never {
    FileHandle.standardError.write(Data((message + "\n").utf8))
    if code == 2 { FileHandle.standardError.write(Data((usage + "\n").utf8)) }
    exit(code)
}

struct Options {
    var video = ""
    var output = ""
    var fps = 10.0
    var from = 0.0
    var to: Double?
    var columns = 5
}

func parse(_ arguments: [String]) -> Options {
    var options = Options()
    var positional: [String] = []
    var index = 0
    func value(_ name: String) -> Double {
        index += 1
        guard index < arguments.count, let number = Double(arguments[index]), number.isFinite else {
            fail(2, "Option \(name) needs a number.")
        }
        return number
    }
    while index < arguments.count {
        let argument = arguments[index]
        switch argument {
        case "--fps":
            options.fps = value(argument)
            guard options.fps > 0, options.fps <= 120 else { fail(2, "--fps must be greater than 0 and at most 120.") }
        case "--from":
            options.from = value(argument)
            guard options.from >= 0 else { fail(2, "--from must not be negative.") }
        case "--to":
            options.to = value(argument)
        case "--columns":
            let number = value(argument)
            guard number >= 1, number <= 50, number == number.rounded() else {
                fail(2, "--columns must be a whole number from 1 to 50.")
            }
            options.columns = Int(number)
        case "-h", "--help":
            print(usage)
            exit(0)
        default:
            if argument.hasPrefix("--") { fail(2, "Unknown option \(argument).") }
            positional.append(argument)
        }
        index += 1
    }
    guard positional.count == 2 else { fail(2, "Give one video file and one output directory.") }
    options.video = positional[0]
    options.output = positional[1]
    if let end = options.to, end <= options.from { fail(2, "--to must be greater than --from.") }
    return options
}

func writePNG(_ image: CGImage, to url: URL) -> Bool {
    guard let destination = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil)
    else { return false }
    CGImageDestinationAddImage(destination, image, nil)
    return CGImageDestinationFinalize(destination)
}

func timeLabel(_ seconds: Double) -> String { String(format: "t=%.2f s", seconds) }

/// One sheet stays readable and small in memory with this many frames.
let maximumFrames = 60
let cellWidth = 240.0

/// A copy of the frame at twice the cell width, for the sheet.
func thumbnail(_ image: CGImage) -> CGImage? {
    let width = Int(cellWidth * 2)
    let height = Int((Double(width) * Double(image.height) / Double(image.width)).rounded())
    guard
        width > 0, height > 0, let space = CGColorSpace(name: CGColorSpace.sRGB),
        let context = CGContext(
            data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
            space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
    else { return nil }
    context.interpolationQuality = .high
    context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
    return context.makeImage()
}

func makeSheet(frames: [(time: Double, image: CGImage)], columns: Int) -> CGImage? {
    let labelHeight = 22.0
    let gap = 8.0
    let aspect = Double(frames[0].image.height) / Double(frames[0].image.width)
    let imageHeight = (cellWidth * aspect).rounded()
    let cellHeight = imageHeight + labelHeight
    let count = min(columns, frames.count)
    let rows = (frames.count + columns - 1) / columns
    let width = Int(Double(count) * (cellWidth + gap) + gap)
    let height = Int(Double(rows) * (cellHeight + gap) + gap)
    guard
        let context = CGContext(
            data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
            space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
    else { return nil }
    context.setFillColor(CGColor(red: 0.93, green: 0.93, blue: 0.94, alpha: 1))
    context.fill(CGRect(x: 0, y: 0, width: width, height: height))
    context.interpolationQuality = .high
    let font = CTFontCreateWithName("Menlo" as CFString, 14, nil)
    for (position, frame) in frames.enumerated() {
        let column = Double(position % columns)
        let row = Double(position / columns)
        let originX = gap + column * (cellWidth + gap)
        let originY = Double(height) - gap - (row + 1) * cellHeight - row * gap
        context.draw(frame.image, in: CGRect(x: originX, y: originY + labelHeight, width: cellWidth, height: imageHeight))
        context.setStrokeColor(CGColor(gray: 0.6, alpha: 1))
        context.stroke(CGRect(x: originX, y: originY + labelHeight, width: cellWidth, height: imageHeight))
        let attributes: [CFString: Any] = [
            kCTFontAttributeName: font, kCTForegroundColorFromContextAttributeName: true,
        ]
        let text = CFAttributedStringCreate(nil, timeLabel(frame.time) as CFString, attributes as CFDictionary)!
        context.setFillColor(CGColor(gray: 0, alpha: 1))
        context.textPosition = CGPoint(x: originX + 4, y: originY + 5)
        CTLineDraw(CTLineCreateWithAttributedString(text), context)
    }
    return context.makeImage()
}

func run() async {
    let options = parse(Array(CommandLine.arguments.dropFirst()))
    guard FileManager.default.fileExists(atPath: options.video) else { fail(3, "File not found: \(options.video)") }
    let outputURL = URL(fileURLWithPath: options.output, isDirectory: true)
    do {
        try FileManager.default.createDirectory(at: outputURL, withIntermediateDirectories: true)
    } catch {
        fail(5, "Cannot create the output directory \(options.output): \(error.localizedDescription)")
    }
    let asset = AVURLAsset(url: URL(fileURLWithPath: options.video))
    let tracks: [AVAssetTrack]
    let duration: Double
    do {
        tracks = try await asset.loadTracks(withMediaType: .video)
        duration = try await asset.load(.duration).seconds
    } catch {
        fail(4, "Cannot read a video track from \(options.video): \(error.localizedDescription)")
    }
    guard !tracks.isEmpty, duration.isFinite, duration > 0 else { fail(4, "No video track in \(options.video).") }
    let end = min(options.to ?? duration, duration)
    guard options.from < end else { fail(2, "--from is not before the end of the video (\(duration) s).") }

    let generator = AVAssetImageGenerator(asset: asset)
    generator.appliesPreferredTrackTransform = true
    generator.requestedTimeToleranceBefore = .zero
    generator.requestedTimeToleranceAfter = .zero
    let count = Int(((end - options.from) * options.fps + 1e-6).rounded(.down)) + 1
    guard count <= maximumFrames else {
        fail(2, "\(count) frames are too many for one sheet (maximum \(maximumFrames)). Use --from and --to, or a lower --fps.")
    }
    // The sheet keeps a small copy of each frame; the full frame goes to its file only.
    var frames: [(time: Double, image: CGImage)] = []
    for index in 0..<count {
        let seconds = options.from + Double(index) / options.fps
        if seconds >= duration { break }
        do {
            let result = try await generator.image(at: CMTime(seconds: seconds, preferredTimescale: 6000))
            let name = String(format: "frame-%04d-t%.3f.png", index, seconds)
            guard writePNG(result.image, to: outputURL.appendingPathComponent(name)) else {
                fail(5, "Cannot write \(name) into \(options.output).")
            }
            guard let small = thumbnail(result.image) else { fail(6, "Cannot scale the frame at \(seconds) s.") }
            frames.append((seconds, small))
        } catch {
            fail(6, "Cannot extract the frame at \(seconds) s: \(error.localizedDescription)")
        }
    }
    guard !frames.isEmpty, let sheet = makeSheet(frames: frames, columns: options.columns) else {
        fail(6, "Cannot build the contact sheet.")
    }
    let sheetURL = outputURL.appendingPathComponent("sheet.png")
    guard writePNG(sheet, to: sheetURL) else { fail(5, "Cannot write sheet.png into \(options.output).") }
    print("Frames: \(frames.count) in \(outputURL.path)")
    print("Sheet: \(sheetURL.path)")
}

await run()
