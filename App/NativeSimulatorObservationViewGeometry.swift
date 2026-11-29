#if DEBUG && targetEnvironment(simulator)
    import Foundation
    import QuartzCore
    import UIKit

    @MainActor
    enum NativeObservationViewGeometry {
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

    enum NativeObservationNumbers {
        static func scalar(_ value: CGFloat) throws -> Double {
            guard value.isFinite else { throw NativeObservationGeometryFailure.invalidGeometry }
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
