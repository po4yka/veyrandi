#if os(iOS)
    import PhotosUI
    import SwiftUI
    import UIKit
    import VeyrandiApplication
    import VeyrandiCore
    import VisionKit

    /// Receipt or photo: take a photo or choose one, crop it, then read the text on this iPhone.
    struct NativeCaptureImageInput: View {
        @Bindable var session: NativeCaptureSession
        let today: FinancialDate
        @Environment(\.locale) private var locale
        @State private var item: PhotosPickerItem?
        @State private var imageData: Data?
        @State private var crop = CGRect(x: 0, y: 0, width: 1, height: 1)
        @State private var camera = false
        /// The chosen photo gave no data. The picker has closed, so the person needs a text.
        @State private var inputFailure: NativeCaptureFailure?
        @State private var processing: Task<Void, Never>?

        var body: some View {
            Form {
                if let imageData, let image = UIImage(data: imageData) {
                    cropSection(image)
                } else {
                    sourceSection
                }
                NativeCaptureRoutePicker(session: session)
                NativeCaptureProgress(session: session)
            }
            .safeAreaInset(edge: .bottom) { dock }
            .onChange(of: item) { _, item in load(item) }
            .fullScreenCover(isPresented: $camera) { documentCamera }
            .onDisappear {
                processing?.cancel()
                processing = nil
            }
        }

        private func cropSection(_ image: UIImage) -> some View {
            Section {
                NativeCaptureCropView(image: image, crop: $crop)
                    .disabled(session.busy)
                    .scanSweep(active: session.phase == .reading || session.phase == .analyzing)
                DisclosureGroup {
                    cropEdges
                } label: {
                    Text.shell("Adjust crop")
                }
                .disabled(session.busy)
                Button {
                    crop = CGRect(x: 0, y: 0, width: 1, height: 1)
                } label: {
                    Text.shell("Use the whole image")
                }
                .disabled(session.busy)
                Button {
                    self.imageData = nil; item = nil
                } label: {
                    Text.shell("Choose another image")
                }
                .disabled(session.busy)
                .accessibilityIdentifier("native.capture.image.retake")
            } header: {
                Text.shell("Move the corners to the receipt")
            } footer: {
                footer
            }
        }

        private var sourceSection: some View {
            Section {
                if VNDocumentCameraViewController.isSupported {
                    Button {
                        camera = true
                    } label: {
                        Label {
                            Text.shell("Take photo")
                        } icon: {
                            Image(systemName: "doc.viewfinder")
                        }
                    }
                    .accessibilityIdentifier("native.capture.image.camera")
                    .disabled(processing != nil || session.busy)
                }
                // The picker label closure is not main-actor isolated, so it reads a captured bundle.
                let bundle = VeyrandiTypography.localizationBundle
                PhotosPicker(selection: $item, matching: .images) {
                    Label {
                        Text("Choose photo", bundle: bundle)
                    } icon: {
                        Image(systemName: "photo")
                    }
                }
                .accessibilityIdentifier("native.capture.image.library")
                .disabled(processing != nil || session.busy)
                if processing != nil { ProgressView() }
            } footer: {
                VStack(alignment: .leading, spacing: 4) {
                    Text.shell("Veyrandi reads the image on this iPhone. You can choose to attach it to the record.")
                    footer
                }
            }
        }

        @ViewBuilder private var dock: some View {
            if imageData != nil {
                NativeCaptureDock(enabled: !session.busy, identifier: "native.capture.image.use") {
                    guard let imageData,
                        let area = try? NativeCaptureCrop(
                            left: crop.minX, top: crop.minY, width: crop.width, height: crop.height)
                    else { return }
                    session.readImage(imageData, crop: area, today: today, locale: locale)
                } label: {
                    Text.shell("Use this area")
                }
            }
        }

        private func load(_ item: PhotosPickerItem?) {
            guard let item else { return }
            inputFailure = nil
            Task {
                let data = try? await item.loadTransferable(type: Data.self)
                // A slow load of an earlier choice must not replace the photo that the person chose after it.
                guard self.item == item else { return }
                if let data {
                    imageData = data; crop = CGRect(x: 0, y: 0, width: 1, height: 1)
                } else {
                    // The same photo can be chosen again only after the failed choice is cleared.
                    self.item = nil
                    inputFailure = .unreadable
                }
            }
        }

        private var documentCamera: some View {
            NativeDocumentCamera { scan in
                camera = false
                inputFailure = nil
                guard scan.pageCount > 0 else { inputFailure = .camera; return }
                guard scan.pageCount <= NativeCaptureInput.maximumDocumentPages else {
                    inputFailure = .tooManyPages
                    return
                }
                processing?.cancel()
                processing = Task {
                    defer { if !Task.isCancelled { processing = nil } }
                    var data: [Data] = []
                    for index in 0..<scan.pageCount {
                        guard !Task.isCancelled else { return }
                        guard let page = await Self.encode(scan.imageOfPage(at: index)) else {
                            inputFailure = .camera
                            return
                        }
                        data.append(page)
                    }
                    guard !Task.isCancelled else { return }
                    if !data.isEmpty { session.readImages(data, today: today, locale: locale) }
                }
            } cancel: {
                camera = false
            } fail: {
                camera = false
                inputFailure = .camera
            }
            .ignoresSafeArea()
        }

        @concurrent
        private static func encode(_ image: UIImage) async -> Data? {
            image.jpegData(compressionQuality: 0.9)
        }

        private var cropEdges: some View {
            VStack(alignment: .leading, spacing: 12) {
                cropControl(
                    "Left edge",
                    value: edge(\.minX) { next in
                        let left = min(next, max(0, crop.maxX - 0.1))
                        crop = CGRect(x: left, y: crop.minY, width: crop.maxX - left, height: crop.height)
                    }, in: 0...max(0.001, crop.maxX - 0.1)
                )
                .accessibilityIdentifier("native.capture.image.crop.left")
                cropControl(
                    "Right edge", value: edge(\.maxX) { crop.size.width = max(0.1, $0 - crop.minX) },
                    in: min(0.999, crop.minX + 0.1)...1)
                cropControl(
                    "Top edge",
                    value: edge(\.minY) { next in
                        let top = min(next, max(0, crop.maxY - 0.1))
                        crop = CGRect(x: crop.minX, y: top, width: crop.width, height: crop.maxY - top)
                    }, in: 0...max(0.001, crop.maxY - 0.1))
                cropControl(
                    "Bottom edge", value: edge(\.maxY) { crop.size.height = max(0.1, $0 - crop.minY) },
                    in: min(0.999, crop.minY + 0.1)...1)
            }
        }

        private func cropControl(
            _ title: LocalizedStringKey, value: Binding<CGFloat>, in range: ClosedRange<CGFloat>
        ) -> some View {
            let amount = Double(value.wrappedValue).formatted(.percent.precision(.fractionLength(0)).locale(locale))
            return Stepper(value: value, in: range, step: 0.01) {
                LabeledContent {
                    Text(verbatim: amount).monospacedDigit().accessibilityHidden(true)
                } label: {
                    Text.shell(title)
                }
            }
            .accessibilityValue(Text(verbatim: amount))
        }

        private typealias EdgeSetter = @MainActor (CGFloat) -> Void

        private func edge(_ path: KeyPath<CGRect, CGFloat>, set: @escaping EdgeSetter) -> Binding<CGFloat> {
            Binding(get: { crop[keyPath: path] }, set: { set($0) })
        }

        private var footer: some View {
            VStack(alignment: .leading, spacing: 4) {
                NativeCapturePathCaption(session: session)
                NativeCaptureFailureText(failure: inputFailure.map { .capture($0) } ?? session.failure)
            }
        }
    }

    /// A crop rectangle with four corner handles over the image, in normalized coordinates.
    struct NativeCaptureCropView: View {
        let image: UIImage
        @Binding var crop: CGRect
        @State private var origin: CGRect?

        var body: some View {
            Image(uiImage: image).resizable().scaledToFit()
                .overlay {
                    GeometryReader { proxy in
                        let size = proxy.size
                        let rect = CGRect(
                            x: crop.minX * size.width, y: crop.minY * size.height,
                            width: crop.width * size.width, height: crop.height * size.height)
                        ZStack(alignment: .topLeading) {
                            Rectangle().fill(.black.opacity(0.35))
                                .mask {
                                    Rectangle().overlay {
                                        Rectangle().frame(width: rect.width, height: rect.height)
                                            .position(x: rect.midX, y: rect.midY).blendMode(.destinationOut)
                                    }
                                    .compositingGroup()
                                }
                            Rectangle().strokeBorder(.tint, lineWidth: 2)
                                .frame(width: rect.width, height: rect.height)
                                .position(x: rect.midX, y: rect.midY)
                            ForEach(Corner.allCases, id: \.self) { corner in
                                Circle().fill(.tint).frame(width: 22, height: 22)
                                    .frame(width: 44, height: 44).contentShape(Rectangle())
                                    .position(corner.point(in: rect))
                                    .gesture(drag(corner, size: size))
                            }
                        }
                    }
                }
                .frame(maxHeight: 420)
                .accessibilityElement()
                .accessibilityLabel(Text.shell("Receipt image"))
                .accessibilityValue(Text.shell("Selected area: \(Int(crop.width * crop.height * 100)) percent"))
                .accessibilityIdentifier("native.capture.image.crop")
        }

        private func drag(_ corner: Corner, size: CGSize) -> some Gesture {
            DragGesture(minimumDistance: 0)
                .onChanged { value in
                    let start = origin ?? crop
                    if origin == nil { origin = crop }
                    let deltaX = value.translation.width / max(size.width, 1)
                    let deltaY = value.translation.height / max(size.height, 1)
                    var minX = start.minX, minY = start.minY, maxX = start.maxX, maxY = start.maxY
                    switch corner {
                    case .topLeading: minX += deltaX; minY += deltaY
                    case .topTrailing: maxX += deltaX; minY += deltaY
                    case .bottomLeading: minX += deltaX; maxY += deltaY
                    case .bottomTrailing: maxX += deltaX; maxY += deltaY
                    }
                    let gap = 0.1
                    minX = min(max(0, minX), maxX - gap); maxX = max(min(1, maxX), minX + gap)
                    minY = min(max(0, minY), maxY - gap); maxY = max(min(1, maxY), minY + gap)
                    crop = CGRect(x: minX, y: minY, width: maxX - minX, height: maxY - minY)
                }
                .onEnded { _ in origin = nil }
        }

        enum Corner: CaseIterable {
            case topLeading, topTrailing, bottomLeading, bottomTrailing
            func point(in rect: CGRect) -> CGPoint {
                switch self {
                case .topLeading: CGPoint(x: rect.minX, y: rect.minY)
                case .topTrailing: CGPoint(x: rect.maxX, y: rect.minY)
                case .bottomLeading: CGPoint(x: rect.minX, y: rect.maxY)
                case .bottomTrailing: CGPoint(x: rect.maxX, y: rect.maxY)
                }
            }
        }
    }

    /// The system document camera. It asks for the camera at its use point.
    struct NativeDocumentCamera: UIViewControllerRepresentable {
        let finish: @MainActor (VNDocumentCameraScan) -> Void
        let cancel: @MainActor () -> Void
        let fail: @MainActor () -> Void

        func makeUIViewController(
            context: UIViewControllerRepresentableContext<Self>
        ) -> VNDocumentCameraViewController {
            let controller = VNDocumentCameraViewController()
            controller.delegate = context.coordinator
            return controller
        }

        func updateUIViewController(
            _ controller: VNDocumentCameraViewController, context: UIViewControllerRepresentableContext<Self>
        ) {}

        func makeCoordinator() -> Coordinator { Coordinator(parent: self) }

        @MainActor
        final class Coordinator: NSObject, @MainActor VNDocumentCameraViewControllerDelegate {
            let parent: NativeDocumentCamera
            init(parent: NativeDocumentCamera) { self.parent = parent }

            func documentCameraViewController(
                _ controller: VNDocumentCameraViewController, didFinishWith scan: VNDocumentCameraScan
            ) {
                parent.finish(scan)
            }

            func documentCameraViewControllerDidCancel(_ controller: VNDocumentCameraViewController) {
                parent.cancel()
            }

            func documentCameraViewController(
                _ controller: VNDocumentCameraViewController, didFailWithError error: any Error
            ) {
                parent.fail()
            }
        }
    }
#endif
