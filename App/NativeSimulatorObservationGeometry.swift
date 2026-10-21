#if DEBUG && targetEnvironment(simulator)
    import Foundation
    import QuartzCore
    import UIKit

    private enum NativeObservationGeometryFailure: Error {
        case window, invalidGeometry, inventoryLimit
    }

    /// Public native metadata only. No record qualifies an image owner, pixel mapping, or contrast.
    @MainActor
    enum NativeSimulatorObservationGeometry {
        static func observe() throws -> [String: Any] {
            let window = try foregroundWindow()
            guard let scene = window.windowScene, window.bounds.width > 0, window.bounds.height > 0 else {
                throw NativeObservationGeometryFailure.window
            }
            let inventory = try inventory(in: window)
            let scrollViews = try NativeObservationViewGeometry.scrollViews(in: window)
            var context = try NativeObservationViewGeometry.pose(window, in: window)
            context["screenBounds"] = try NativeObservationNumbers.rect(scene.screen.bounds)
            context["screenNativeBounds"] = try NativeObservationNumbers.rect(scene.screen.nativeBounds)
            context["screenScale"] = try NativeObservationNumbers.positive(scene.screen.scale)
            context["screenNativeScale"] = try NativeObservationNumbers.positive(scene.screen.nativeScale)
            context["interfaceOrientation"] = scene.effectiveGeometry.interfaceOrientation.rawValue
            context["isKeyWindow"] = window.isKeyWindow
            context["safeAreaInsets"] = try NativeObservationNumbers.insets(window.safeAreaInsets)
            return [
                "role": "publicNativeChromeMetadata", "qualified": false, "window": context,
                "viewsVisited": inventory.visited, "barCount": inventory.bars.count,
                "imageCount": inventory.images.count, "bars": inventory.bars, "images": inventory.images,
                "scrollViewCount": scrollViews.count, "scrollViews": scrollViews,
                "knownBudgetContext": inventory.bars.count == 1
                    && inventory.bars.first?["knownContrastLimitTopItem"] as? Bool == true,
            ]
        }

        static func knownBudgetImageContext() throws -> (window: UIWindow, image: UIImageView) {
            let window = try foregroundWindow()
            let found = try inventory(in: window)
            guard found.objects.count == 1, found.objects.first?.topItem?.title == "Contrast limit",
                found.imageViews.count == 1, let image = found.imageViews.first, image.window === window
            else { throw NativeObservationGeometryFailure.window }
            return (window, image)
        }

        static func clippingAncestors(
            of image: UIImageView, in window: UIWindow
        ) throws -> [NativeSimulatorObservationClip] {
            try NativeObservationViewGeometry.clippingAncestors(of: image, in: window)
        }

        private static func foregroundWindow() throws -> UIWindow {
            let windows = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
                .filter { $0.activationState == .foregroundActive }.flatMap(\.windows)
                .filter { $0.isKeyWindow && !$0.isHidden && $0.alpha > 0 && $0.windowLevel == .normal }
            guard windows.count == 1, let window = windows.first else {
                throw NativeObservationGeometryFailure.window
            }
            return window
        }

        private struct Inventory {
            var visited = 0
            var objects: [UINavigationBar] = []
            var bars: [[String: Any]] = []
            var images: [[String: Any]] = []
            var imageViews: [UIImageView] = []
        }

        private static func inventory(in window: UIWindow) throws -> Inventory {
            var result = Inventory()
            var queue: [UIView] = [window]
            while result.visited < queue.count {
                let view = queue[result.visited]
                result.visited += 1
                _ = try NativeObservationNumbers.rect(view.bounds)
                _ = try NativeObservationNumbers.affine(view.transform)
                _ = try NativeObservationNumbers.scalar(view.alpha)
                if view.isHidden || view.alpha <= 0 { continue }
                // Zero-size containers may have visible, unclipped descendants. Do not prune them.
                let children = view.subviews
                guard queue.count + children.count <= 20_000 else {
                    throw NativeObservationGeometryFailure.inventoryLimit
                }
                queue.append(contentsOf: children)
                if let bar = view as? UINavigationBar {
                    var record = try NativeObservationViewGeometry.pose(bar, in: window)
                    record["index"] = result.bars.count
                    record["knownContrastLimitTopItem"] = bar.topItem?.title == "Contrast limit"
                    result.objects.append(bar); result.bars.append(record)
                }
                if let image = view as? UIImageView {
                    try appendImage(image, in: window, to: &result)
                }
            }
            return result
        }

        private static func appendImage(_ image: UIImageView, in window: UIWindow, to result: inout Inventory) throws {
            guard let bar = containingBar(image), let index = result.objects.firstIndex(where: { $0 === bar }) else {
                return
            }
            guard result.images.count < 16 else { throw NativeObservationGeometryFailure.inventoryLimit }
            var record = try imageRecord(image, bar: bar, window: window)
            record["index"] = result.images.count; record["barIndex"] = index
            result.images.append(record)
            result.imageViews.append(image)
        }

        private static func containingBar(_ view: UIView) -> UINavigationBar? {
            var ancestor = view.superview
            while let current = ancestor {
                if let bar = current as? UINavigationBar { return bar }
                ancestor = current.superview
            }
            return nil
        }

        private static func imageRecord(
            _ view: UIImageView, bar: UINavigationBar, window: UIWindow
        ) throws -> [String: Any] {
            var record = try NativeObservationViewGeometry.pose(view, in: window)
            record["frameInBar"] = try NativeObservationNumbers.rect(view.convert(view.bounds, to: bar))
            record["ancestors"] = try NativeObservationViewGeometry.ancestors(of: view, in: window)
            record["knownContrastLimitTopItem"] = bar.topItem?.title == "Contrast limit"
            record["image"] = try imageMetadata(view.image)
            record["highlightedImage"] = try imageMetadata(view.highlightedImage)
            record["highlighted"] = view.isHighlighted
            record["animating"] = view.isAnimating
            record["animationImageCount"] = view.animationImages?.count ?? 0
            record["highlightedAnimationImageCount"] = view.highlightedAnimationImages?.count ?? 0
            record["animationDuration"] = try NativeObservationNumbers.scalar(CGFloat(view.animationDuration))
            record["animationRepeatCount"] = view.animationRepeatCount
            record["hasPreferredSymbolConfiguration"] = view.preferredSymbolConfiguration != nil
            let preferred = view.preferredSymbolConfiguration
            if let preferred, let configuration = view.image?.symbolConfiguration {
                record["preferredEqualsImageSymbolConfiguration"] = preferred.isEqual(to: configuration)
            } else {
                record["preferredEqualsImageSymbolConfiguration"] = NSNull()
            }
            record["button"] = try buttonRecord(for: view, stoppingAt: bar, window: window)
            return record
        }

        private static func imageMetadata(_ image: UIImage?) throws -> Any {
            guard let image else { return NSNull() }
            var record: [String: Any] = [
                "size": try NativeObservationNumbers.size(image.size),
                "scale": try NativeObservationNumbers.positive(image.scale), "symbol": image.isSymbolImage,
                "orientation": image.imageOrientation.rawValue, "renderingMode": image.renderingMode.rawValue,
                "hasConfiguration": image.configuration != nil,
                "hasSymbolConfiguration": image.symbolConfiguration != nil,
                "hasCGImage": image.cgImage != nil, "hasCIImage": image.ciImage != nil,
                "embeddedAnimationImageCount": image.images?.count ?? 0,
            ]
            if let scale = image.configuration?.traitCollection?.displayScale {
                record["configurationDisplayScale"] = try NativeObservationNumbers.scalar(scale)
            } else {
                record["configurationDisplayScale"] = NSNull()
            }
            return record
        }

        private static func buttonRecord(
            for image: UIImageView, stoppingAt bar: UINavigationBar, window: UIWindow
        ) throws -> Any {
            var ancestor = image.superview
            while let current = ancestor, current !== bar {
                if let button = current as? UIButton {
                    var record = try NativeObservationViewGeometry.pose(button, in: window)
                    record["imageFrameInButton"] = try NativeObservationNumbers.rect(
                        image.convert(image.bounds, to: button))
                    record["knownPlanningAccessibilityLabel"] = button.accessibilityLabel == "Planning"
                    record["knownBackButtonIdentifier"] = button.accessibilityIdentifier == "BackButton"
                    record["ownsImageView"] = button.imageView === image
                    record["currentImageIsImageViewImage"] = button.currentImage === image.image
                    record["enabled"] = button.isEnabled; record["state"] = button.state.rawValue
                    return record
                }
                ancestor = current.superview
            }
            return NSNull()
        }
    }

    @MainActor
    private enum NativeObservationViewGeometry {
        /// Every scroll view under the selected actual window, including hidden and offscreen branches.
        static func scrollViews(in window: UIWindow) throws -> [[String: Any]] {
            var queue: [UIView] = [window], records: [[String: Any]] = []
            var visited = 0
            while visited < queue.count {
                let view = queue[visited]
                visited += 1
                guard queue.count + view.subviews.count <= 20_000 else {
                    throw NativeObservationGeometryFailure.inventoryLimit
                }
                queue.append(contentsOf: view.subviews)
                guard let scroll = view as? UIScrollView else { continue }
                let frame = scroll.convert(scroll.bounds, to: window)
                records.append([
                    "index": records.count, "bounds": try NativeObservationNumbers.rect(scroll.bounds),
                    "frame": try NativeObservationNumbers.rect(scroll.frame),
                    "frameInWindow": try NativeObservationNumbers.rect(frame),
                    "frameInScreen": try NativeObservationNumbers.rect(
                        window.convert(frame, to: window.screen.coordinateSpace)),
                    "safeAreaInsets": try NativeObservationNumbers.insets(scroll.safeAreaInsets),
                    "contentInset": try NativeObservationNumbers.insets(scroll.contentInset),
                    "adjustedContentInset": try NativeObservationNumbers.insets(scroll.adjustedContentInset),
                    "contentOffset": try NativeObservationNumbers.point(scroll.contentOffset),
                    "contentSize": try NativeObservationNumbers.size(scroll.contentSize),
                    "clipsToBounds": scroll.clipsToBounds, "hidden": scroll.isHidden,
                    "alpha": try NativeObservationNumbers.scalar(scroll.alpha),
                    "isScrollEnabled": scroll.isScrollEnabled, "sameOwnWindow": scroll.window === window,
                ])
            }
            return records
        }

        static func pose(_ view: UIView, in window: UIWindow) throws -> [String: Any] {
            let frame = view.convert(view.bounds, to: window)
            return [
                "bounds": try NativeObservationNumbers.rect(view.bounds),
                "frame": try NativeObservationNumbers.rect(view.frame),
                "frameInWindow": try NativeObservationNumbers.rect(frame),
                "frameInScreen": try NativeObservationNumbers.rect(
                    window.convert(frame, to: window.screen.coordinateSpace)),
                "transform": try NativeObservationNumbers.affine(view.transform),
                "layerTransform": try NativeObservationNumbers.transform(view.layer.transform),
                "sublayerTransform": try NativeObservationNumbers.transform(view.layer.sublayerTransform),
                "alpha": try NativeObservationNumbers.scalar(view.alpha),
                "layerOpacity": try NativeObservationNumbers.scalar(CGFloat(view.layer.opacity)),
                "contentScale": try NativeObservationNumbers.positive(view.contentScaleFactor),
                "layerContentsScale": try NativeObservationNumbers.positive(view.layer.contentsScale),
                "contentMode": view.contentMode.rawValue, "opaque": view.isOpaque, "layerOpaque": view.layer.isOpaque,
                "hidden": view.isHidden, "layerHidden": view.layer.isHidden, "clipsToBounds": view.clipsToBounds,
                "masksToBounds": view.layer.masksToBounds, "hasLayerMask": view.layer.mask != nil,
                "cornerRadius": try NativeObservationNumbers.scalar(view.layer.cornerRadius),
                "maskedCorners": view.layer.maskedCorners.rawValue, "sameOwnWindow": view.window === window,
                "intersectsWindow": frame.intersects(window.bounds), "containedInWindow": window.bounds.contains(frame),
                "hasLayerAnimations": !(view.layer.animationKeys() ?? []).isEmpty,
                "presentationMatchesModel": try presentationMatches(view.layer),
            ]
        }

        static func ancestors(of view: UIView, in window: UIWindow) throws -> [String: Any] {
            var ancestor: UIView? = view
            var records: [[String: Any]] = []
            var effectiveAlpha: CGFloat = 1
            var effectiveOpacity: CGFloat = 1
            while let current = ancestor {
                guard records.count < 20_000 else { throw NativeObservationGeometryFailure.inventoryLimit }
                effectiveAlpha *= current.alpha; effectiveOpacity *= CGFloat(current.layer.opacity)
                var record: [String: Any] = [
                    "boundsInWindow": try NativeObservationNumbers.rect(current.convert(current.bounds, to: window)),
                    "transform": try NativeObservationNumbers.affine(current.transform),
                    "alpha": try NativeObservationNumbers.scalar(current.alpha),
                    "layerOpacity": try NativeObservationNumbers.scalar(CGFloat(current.layer.opacity)),
                    "hidden": current.isHidden || current.layer.isHidden,
                    "clips": current.clipsToBounds || current.layer.masksToBounds,
                    "mask": current.layer.mask != nil,
                    "cornerRadius": try NativeObservationNumbers.scalar(current.layer.cornerRadius),
                    "layerTransform": try NativeObservationNumbers.transform(current.layer.transform),
                    "sublayerTransform": try NativeObservationNumbers.transform(current.layer.sublayerTransform),
                    "animated": !(current.layer.animationKeys() ?? []).isEmpty,
                    "presentationMatchesModel": try presentationMatches(current.layer),
                ]
                if current.clipsToBounds || current.layer.masksToBounds {
                    record["cornerCurve"] = curveName(current.layer.cornerCurve)
                }
                records.append(record)
                if current === window {
                    return [
                        "statesFromImageToWindow": records,
                        "effectiveViewAlpha": try NativeObservationNumbers.scalar(effectiveAlpha),
                        "effectiveLayerOpacity": try NativeObservationNumbers.scalar(effectiveOpacity),
                    ]
                }
                ancestor = current.superview
            }
            throw NativeObservationGeometryFailure.window
        }

        static func clippingAncestors(
            of image: UIImageView, in window: UIWindow
        ) throws -> [NativeSimulatorObservationClip] {
            var result: [NativeSimulatorObservationClip] = []
            var ancestor: UIView? = image
            var visited = 0
            while let view = ancestor {
                visited += 1
                guard visited <= 20_000, CATransform3DIsAffine(view.layer.transform),
                    CATransform3DIsAffine(view.layer.sublayerTransform)
                else { throw NativeObservationGeometryFailure.invalidGeometry }
                if view.clipsToBounds || view.layer.masksToBounds {
                    result.append(try clip(view, in: window))
                }
                if view === window { return result }
                ancestor = view.superview
            }
            throw NativeObservationGeometryFailure.window
        }

        private static func clip(_ view: UIView, in window: UIWindow) throws -> NativeSimulatorObservationClip {
            let bounds = view.bounds, screen = window.screen.coordinateSpace
            let origin = view.convert(CGPoint(x: bounds.minX, y: bounds.minY), to: screen)
            let right = view.convert(CGPoint(x: bounds.maxX, y: bounds.minY), to: screen)
            let bottom = view.convert(CGPoint(x: bounds.minX, y: bounds.maxY), to: screen)
            let corner = view.convert(CGPoint(x: bounds.maxX, y: bounds.maxY), to: screen)
            guard right.y == origin.y, bottom.x == origin.x, corner == CGPoint(x: right.x, y: bottom.y),
                right.x > origin.x, bottom.y > origin.y, bounds.width > 0, bounds.height > 0
            else { throw NativeObservationGeometryFailure.invalidGeometry }
            _ = try NativeObservationNumbers.rect(bounds)
            let frame = CGRect(x: origin.x, y: origin.y, width: right.x - origin.x, height: bottom.y - origin.y)
            _ = try NativeObservationNumbers.rect(frame)
            let radius = view.layer.cornerRadius
            _ = try NativeObservationNumbers.scalar(radius)
            return NativeSimulatorObservationClip(
                localBounds: bounds, screenFrame: frame, radius: radius, curve: curveName(view.layer.cornerCurve),
                maskedCorners: view.layer.maskedCorners.rawValue, clipsToBounds: view.clipsToBounds,
                masksToBounds: view.layer.masksToBounds)
        }

        private static func curveName(_ curve: CALayerCornerCurve) -> String {
            if curve == .circular { return "circular" }
            if curve == .continuous { return "continuous" }
            return "unknown"
        }

        private static func presentationMatches(_ layer: CALayer) throws -> Any {
            _ = try NativeObservationNumbers.rect(layer.bounds)
            _ = try NativeObservationNumbers.point(layer.position)
            guard let presentation = layer.presentation() else { return NSNull() }
            _ = try NativeObservationNumbers.rect(presentation.bounds)
            _ = try NativeObservationNumbers.point(presentation.position)
            _ = try NativeObservationNumbers.transform(presentation.transform)
            _ = try NativeObservationNumbers.transform(presentation.sublayerTransform)
            _ = try NativeObservationNumbers.scalar(CGFloat(presentation.opacity))
            return presentation.bounds == layer.bounds && presentation.position == layer.position
                && CATransform3DEqualToTransform(presentation.transform, layer.transform)
                && CATransform3DEqualToTransform(presentation.sublayerTransform, layer.sublayerTransform)
                && presentation.opacity == layer.opacity && presentation.isHidden == layer.isHidden
        }
    }

    private enum NativeObservationNumbers {
        static func scalar(_ value: CGFloat) throws -> Double {
            guard value.isFinite else { throw NativeObservationGeometryFailure.invalidGeometry }
            // JSON has one canonical zero; UIKit transforms may contain negative floating-point zero.
            return value == 0 ? 0 : Double(value)
        }

        static func positive(_ value: CGFloat) throws -> Double {
            guard value > 0 else { throw NativeObservationGeometryFailure.invalidGeometry }
            return try scalar(value)
        }

        static func rect(_ rect: CGRect) throws -> [Double] {
            guard !rect.isNull, !rect.isInfinite, rect.maxX.isFinite, rect.maxY.isFinite,
                rect.size.width >= 0, rect.size.height >= 0
            else {
                throw NativeObservationGeometryFailure.invalidGeometry
            }
            return try [rect.origin.x, rect.origin.y, rect.size.width, rect.size.height].map(scalar)
        }

        static func insets(_ insets: UIEdgeInsets) throws -> [Double] {
            try [insets.top, insets.left, insets.bottom, insets.right].map(scalar)
        }

        static func point(_ point: CGPoint) throws -> [Double] {
            try [point.x, point.y].map(scalar)
        }

        static func size(_ size: CGSize) throws -> [Double] {
            guard size.width >= 0, size.height >= 0 else { throw NativeObservationGeometryFailure.invalidGeometry }
            return try [size.width, size.height].map(scalar)
        }

        static func affine(_ transform: CGAffineTransform) throws -> [Double] {
            try [transform.a, transform.b, transform.c, transform.d, transform.tx, transform.ty].map(scalar)
        }

        static func transform(_ transform: CATransform3D) throws -> [Double] {
            try [
                transform.m11, transform.m12, transform.m13, transform.m14,
                transform.m21, transform.m22, transform.m23, transform.m24,
                transform.m31, transform.m32, transform.m33, transform.m34,
                transform.m41, transform.m42, transform.m43, transform.m44,
            ].map(scalar)
        }
    }
#endif
