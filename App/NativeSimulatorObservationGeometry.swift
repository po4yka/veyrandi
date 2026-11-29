#if DEBUG && targetEnvironment(simulator)
    import Foundation
    import QuartzCore
    import UIKit

    enum NativeObservationGeometryFailure: Error {
        case window, invalidGeometry, inventoryLimit
    }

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
#endif
