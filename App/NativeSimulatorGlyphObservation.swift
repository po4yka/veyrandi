#if DEBUG && targetEnvironment(simulator)
    import CoreFoundation
    import CoreGraphics
    import Foundation
    import QuartzCore
    import UIKit

    private enum NativeGlyphObservationFailure: Error {
        case request, context, mapping, unstable, encoding, unsupportedClip
    }

    /// A public snapshot candidate with its actual completeness result, not accepted contrast evidence.
    @MainActor
    enum NativeSimulatorGlyphObservation {
        static func observe(windowFrame: Any?, backFrame: Any?) throws -> [String: Any] {
            let requestedWindow = try NativeGlyphJSON.requestRect(windowFrame)
            let requestedBack = try NativeGlyphJSON.requestRect(backFrame)
            let context = try NativeSimulatorObservationGeometry.knownBudgetImageContext()
            let before = try NativeSimulatorObservationGeometry.observe()
            try requireStable(before)
            let image = context.image, window = context.window
            let mapping = try drawMapping(image: image, window: window, expected: requestedWindow, back: requestedBack)
            let backing = try NativeGlyphBacking.metadata(image.layer)
            let drawState = try NativeGlyphResolvedDrawState(image)
            let clips = try NativeSimulatorObservationGeometry.clippingAncestors(of: image, in: window)
                .map { try $0.metadata(in: requestedBack) }
            let rendered = render(image, mapping: mapping, size: requestedBack.size)
            let png = rendered.png
            let after = try NativeSimulatorObservationGeometry.observe()
            try requireStable(after)
            let current = try NativeSimulatorObservationGeometry.knownBudgetImageContext()
            try drawState.requireUnchanged(image)
            let afterClips = try NativeSimulatorObservationGeometry.clippingAncestors(of: image, in: window)
                .map { try $0.metadata(in: requestedBack) }
            guard current.window === window, current.image === image,
                try NativeGlyphJSON.bytes(before) == NativeGlyphJSON.bytes(after),
                try NativeGlyphJSON.bytes(backing) == NativeGlyphJSON.bytes(NativeGlyphBacking.metadata(image.layer)),
                try NativeGlyphJSON.bytes(["clips": clips]) == NativeGlyphJSON.bytes(["clips": afterClips]),
                !png.isEmpty
            else { throw NativeGlyphObservationFailure.unstable }
            let images = before["images"] as? [[String: Any]]
            let state = images?.first
            return [
                "role": "nativeImageViewAlphaCandidate", "qualified": false, "complete": rendered.complete,
                "clips": clips, "stableResolvedDrawState": true,
                "png": png.base64EncodedString(), "windowFrame": NativeGlyphJSON.rect(requestedWindow),
                "backFrame": NativeGlyphJSON.rect(requestedBack),
                "imageFrameInBack": NativeGlyphJSON.rect(mapping.rect),
                "scale": Double(mapping.scale), "pixelWidth": mapping.width, "pixelHeight": mapping.height,
                "matchingAncestorCount": mapping.ancestors, "stablePublicMetadata": true, "backing": backing,
                "alphaAdopted": false, "viewBounds": NativeGlyphJSON.rect(image.bounds),
                "imageFrameInScreen": NativeGlyphJSON.rect(
                    image.convert(image.bounds, to: window.screen.coordinateSpace)),
                "ancestors": state?["ancestors"] ?? NSNull(), "imageMetadata": state?["image"] ?? NSNull(),
                "preferredEqualsImageSymbolConfiguration": state?["preferredEqualsImageSymbolConfiguration"]
                    ?? NSNull(),
            ]
        }

        private static func render(
            _ image: UIImageView, mapping: Mapping, size: CGSize
        ) -> (png: Data, complete: Bool) {
            let format = UIGraphicsImageRendererFormat()
            format.scale = mapping.scale; format.opaque = false; format.preferredRange = .standard
            let renderer = UIGraphicsImageRenderer(size: size, format: format)
            var complete = false
            let png = renderer.pngData { output in
                let graphics = output.cgContext
                graphics.clear(CGRect(origin: .zero, size: size))
                graphics.translateBy(x: mapping.rect.minX, y: mapping.rect.minY)
                graphics.scaleBy(
                    x: mapping.rect.width / image.bounds.width, y: mapping.rect.height / image.bounds.height)
                graphics.translateBy(x: -image.bounds.minX, y: -image.bounds.minY)
                complete = image.drawHierarchy(in: image.bounds, afterScreenUpdates: false)
            }
            return (png, complete)
        }

        private static func requireStable(_ geometry: [String: Any]) throws {
            guard geometry["knownBudgetContext"] as? Bool == true,
                let images = geometry["images"] as? [[String: Any]], images.count == 1, let image = images.first,
                image["animating"] as? Bool == false, image["highlighted"] as? Bool == false,
                image["animationImageCount"] as? Int == 0, image["highlightedAnimationImageCount"] as? Int == 0,
                let button = image["button"] as? [String: Any], button["ownsImageView"] as? Bool == true,
                let ancestors = image["ancestors"] as? [String: Any],
                let states = ancestors["statesFromImageToWindow"] as? [[String: Any]], !states.isEmpty
            else { throw NativeGlyphObservationFailure.context }
            let stable = states.allSatisfy {
                $0["alpha"] as? Double == 1 && $0["layerOpacity"] as? Double == 1
                    && $0["hidden"] as? Bool == false && $0["animated"] as? Bool == false
                    && $0["presentationMatchesModel"] as? Bool == true && $0["mask"] as? Bool == false
            }
            guard stable else { throw NativeGlyphObservationFailure.unstable }
        }

        private struct Mapping {
            let rect: CGRect
            let scale: CGFloat
            let width: Int
            let height: Int
            let ancestors: Int
        }

        private static func drawMapping(
            image: UIImageView, window: UIWindow, expected: CGRect, back: CGRect
        ) throws -> Mapping {
            let screen = window.screen.coordinateSpace
            let actualWindow = window.convert(window.bounds, to: screen)
            let actualImage = image.convert(image.bounds, to: screen)
            let scale = window.screen.scale
            guard actualWindow == expected, back.contains(actualImage), expected.contains(back),
                image.bounds.width > 0, image.bounds.height > 0, scale.isFinite, scale > 0
            else { throw NativeGlyphObservationFailure.mapping }
            let pixels = [back.minX, back.minY, back.width, back.height].map { $0 * scale }
            guard pixels.allSatisfy({ $0.isFinite && $0.rounded() == $0 }),
                pixels[2] > 0, pixels[3] > 0, pixels[2] <= 512, pixels[3] <= 512
            else { throw NativeGlyphObservationFailure.mapping }
            try requireAxisAligned(image, in: window)
            let matches = matchingAncestors(image: image, window: window, back: back)
            guard matches > 0 else { throw NativeGlyphObservationFailure.context }
            // The complete view, not a selected glyph crop, is mapped into the whole original AX control canvas.
            let destination = actualImage.offsetBy(dx: -back.minX, dy: -back.minY)
            return Mapping(
                rect: destination, scale: scale, width: Int(pixels[2]), height: Int(pixels[3]), ancestors: matches)
        }

        private static func requireAxisAligned(_ image: UIImageView, in window: UIWindow) throws {
            var ancestor: UIView? = image
            while let current = ancestor {
                guard CATransform3DIsAffine(current.layer.transform),
                    CATransform3DIsAffine(current.layer.sublayerTransform)
                else { throw NativeGlyphObservationFailure.mapping }
                if current === window { break }
                ancestor = current.superview
            }
            let bounds = image.bounds, screen = window.screen.coordinateSpace
            let origin = image.convert(CGPoint(x: bounds.minX, y: bounds.minY), to: screen)
            let right = image.convert(CGPoint(x: bounds.maxX, y: bounds.minY), to: screen)
            let bottom = image.convert(CGPoint(x: bounds.minX, y: bounds.maxY), to: screen)
            let corner = image.convert(CGPoint(x: bounds.maxX, y: bounds.maxY), to: screen)
            guard right.y == origin.y, bottom.x == origin.x, corner == CGPoint(x: right.x, y: bottom.y),
                right.x > origin.x, bottom.y > origin.y
            else {
                throw NativeGlyphObservationFailure.mapping
            }
        }

        private static func matchingAncestors(image: UIImageView, window: UIWindow, back: CGRect) -> Int {
            var ancestor = image.superview
            var matches = 0
            while let current = ancestor, current !== window, !(current is UINavigationBar) {
                if current.convert(current.bounds, to: window.screen.coordinateSpace) == back { matches += 1 }
                ancestor = current.superview
            }
            return matches
        }
    }

    @MainActor
    struct NativeSimulatorObservationClip {
        let localBounds: CGRect
        let screenFrame: CGRect
        let radius: CGFloat
        let curve: String
        let maskedCorners: UInt
        let clipsToBounds: Bool
        let masksToBounds: Bool

        fileprivate func metadata(in back: CGRect) throws -> [String: Any] {
            guard ["circular", "continuous"].contains(curve), radius >= 0,
                radius <= min(localBounds.width, localBounds.height) / 2, maskedCorners & ~UInt(15) == 0
            else { throw NativeGlyphObservationFailure.unsupportedClip }
            let local: CGRect
            if radius == 0 {
                local = localBounds
            } else if curve == "circular" {
                // This inscribed rectangle is conservative for circular corners, including a full-radius capsule.
                local = localBounds.insetBy(dx: radius / 2, dy: radius / 2)
            } else {
                guard localBounds.width == localBounds.height, radius == localBounds.width / 2, maskedCorners == 15
                else { throw NativeGlyphObservationFailure.unsupportedClip }
                // Apple Tech Talk 10857 calls continuous corners a squircle. The central half lies in its
                // edge-midpoint convex hull: a geometric profile inference, not an exact GPU shape formula.
                // https://developer.apple.com/videos/play/tech-talks/10857/?time=971
                local = localBounds.insetBy(dx: localBounds.width / 4, dy: localBounds.height / 4)
            }
            let scaleX = screenFrame.width / localBounds.width, scaleY = screenFrame.height / localBounds.height
            let screen = CGRect(
                x: screenFrame.minX + (local.minX - localBounds.minX) * scaleX,
                y: screenFrame.minY + (local.minY - localBounds.minY) * scaleY,
                width: local.width * scaleX, height: local.height * scaleY)
            guard screen.minX.isFinite, screen.minY.isFinite, screen.maxX.isFinite, screen.maxY.isFinite,
                screen.width > 0, screen.height > 0
            else { throw NativeGlyphObservationFailure.mapping }
            return [
                "localBounds": NativeGlyphJSON.rect(localBounds), "curve": curve, "maskedCorners": maskedCorners,
                "cornerRadius": radius == 0 ? 0 : Double(radius), "screenFrame": NativeGlyphJSON.rect(screenFrame),
                "safeFrameInBack": NativeGlyphJSON.rect(screen.offsetBy(dx: -back.minX, dy: -back.minY)),
                "clipsToBounds": clipsToBounds, "masksToBounds": masksToBounds, "positiveAxisScreenMapping": true,
            ]
        }
    }

    @MainActor
    private struct NativeGlyphResolvedDrawState {
        let image: UIImage
        let preferred: UIImage.SymbolConfiguration
        let traits: Data
        let tint: CGColor
        let tintAdjustment: UIView.TintAdjustmentMode

        init(_ view: UIImageView) throws {
            guard let image = view.image, let preferred = view.preferredSymbolConfiguration else {
                throw NativeGlyphObservationFailure.context
            }
            self.image = image; self.preferred = preferred
            traits = try Self.traits(view.traitCollection)
            tint = view.tintColor.resolvedColor(with: view.traitCollection).cgColor
            tintAdjustment = view.tintAdjustmentMode
            guard tint.alpha.isFinite, tint.components?.allSatisfy(\.isFinite) == true else {
                throw NativeGlyphObservationFailure.context
            }
        }

        func requireUnchanged(_ view: UIImageView) throws {
            guard view.image === image, let current = view.preferredSymbolConfiguration,
                preferred.isEqual(to: current), traits == (try Self.traits(view.traitCollection)),
                tint == view.tintColor.resolvedColor(with: view.traitCollection).cgColor,
                tintAdjustment == view.tintAdjustmentMode
            else { throw NativeGlyphObservationFailure.unstable }
        }

        private static func traits(_ value: UITraitCollection) throws -> Data {
            guard value.displayScale.isFinite, value.displayScale > 0 else {
                throw NativeGlyphObservationFailure.context
            }
            return try NativeGlyphJSON.bytes([
                "displayScale": Double(value.displayScale), "style": value.userInterfaceStyle.rawValue,
                "contrast": value.accessibilityContrast.rawValue, "gamut": value.displayGamut.rawValue,
                "contentSize": value.preferredContentSizeCategory.rawValue,
                "layoutDirection": value.layoutDirection.rawValue, "legibilityWeight": value.legibilityWeight.rawValue,
                "interfaceLevel": value.userInterfaceLevel.rawValue,
            ])
        }
    }

    private enum NativeGlyphJSON {
        static func requestRect(_ value: Any?) throws -> CGRect {
            guard let values = value as? [NSNumber], values.count == 4,
                values.allSatisfy({ CFGetTypeID($0) == CFNumberGetTypeID() && $0.doubleValue.isFinite })
            else { throw NativeGlyphObservationFailure.request }
            let numbers = values.map { CGFloat($0.doubleValue) }
            guard numbers[2] > 0, numbers[3] > 0 else { throw NativeGlyphObservationFailure.request }
            let result = CGRect(x: numbers[0], y: numbers[1], width: numbers[2], height: numbers[3])
            guard result.maxX.isFinite, result.maxY.isFinite else { throw NativeGlyphObservationFailure.request }
            return result
        }

        static func rect(_ rect: CGRect) -> [Double] {
            [rect.minX, rect.minY, rect.width, rect.height].map { $0 == 0 ? 0 : Double($0) }
        }

        static func bytes(_ object: [String: Any]) throws -> Data {
            try JSONSerialization.data(withJSONObject: object, options: [.sortedKeys])
        }

        static func scalars(_ values: CGFloat...) throws -> [Double] {
            guard values.allSatisfy(\.isFinite) else { throw NativeGlyphObservationFailure.context }
            return values.map { $0 == 0 ? 0 : Double($0) }
        }
    }

    @MainActor
    private enum NativeGlyphBacking {
        static func metadata(_ layer: CALayer) throws -> [String: Any] {
            // Only the observed plain image-view profile supplies glyph coverage. Extra painting is unsupported.
            guard layer.sublayers?.isEmpty != false, layer.backgroundColor?.alpha ?? 0 == 0,
                layer.borderWidth == 0, layer.shadowOpacity == 0, layer.filters?.isEmpty != false,
                layer.backgroundFilters?.isEmpty != false, layer.compositingFilter == nil,
                !layer.shouldRasterize, !layer.isOpaque, layer.mask == nil
            else { throw NativeGlyphObservationFailure.context }
            var result: [String: Any] = [
                "contents": contents(layer.contents), "contentsRect": NativeGlyphJSON.rect(layer.contentsRect),
                "contentsCenter": NativeGlyphJSON.rect(layer.contentsCenter),
                "contentsGravity": layer.contentsGravity.rawValue,
                "sublayerCount": layer.sublayers?.count ?? 0, "hasMask": layer.mask != nil,
                "masksToBounds": layer.masksToBounds, "opaque": layer.isOpaque,
                "hasBackground": layer.backgroundColor != nil, "hasShadowPath": layer.shadowPath != nil,
                "hasCompositingFilter": layer.compositingFilter != nil,
                "filterCount": layer.filters?.count ?? 0, "backgroundFilterCount": layer.backgroundFilters?.count ?? 0,
                "rasterized": layer.shouldRasterize,
            ]
            let values = try NativeGlyphJSON.scalars(
                layer.contentsScale, layer.backgroundColor?.alpha ?? 0, CGFloat(layer.shadowOpacity),
                layer.shadowRadius,
                layer.shadowOffset.width, layer.shadowOffset.height, layer.borderWidth, layer.borderColor?.alpha ?? 0,
                layer.cornerRadius)
            let names = [
                "contentsScale", "backgroundAlpha", "shadowOpacity", "shadowRadius", "shadowOffsetWidth",
                "shadowOffsetHeight", "borderWidth", "borderAlpha", "cornerRadius",
            ]
            for (name, value) in zip(names, values) { result[name] = value }
            let rectangles = [layer.contentsRect, layer.contentsCenter]
            guard
                rectangles.allSatisfy({
                    !$0.isNull && !$0.isInfinite && $0.minX.isFinite && $0.minY.isFinite
                        && $0.maxX.isFinite && $0.maxY.isFinite && $0.width.isFinite && $0.height.isFinite
                })
            else { throw NativeGlyphObservationFailure.context }
            return result
        }

        private static func contents(_ value: Any?) -> [String: Any] {
            guard let value else { return ["kind": "none"] }
            let reference = value as CFTypeRef
            guard CFGetTypeID(reference) == CGImage.typeID else { return ["kind": "other"] }
            // CALayer exposes Any; its public CF type ID proves this read-only CGImage bridge.
            let image = unsafeDowncast(reference, to: CGImage.self)
            return [
                "kind": "CGImage", "pixelWidth": image.width, "pixelHeight": image.height,
                "bitsPerComponent": image.bitsPerComponent, "bitsPerPixel": image.bitsPerPixel,
                "bytesPerRow": image.bytesPerRow, "alphaInfo": image.alphaInfo.rawValue,
                "bitmapInfo": image.bitmapInfo.rawValue,
            ]
        }
    }
#endif
