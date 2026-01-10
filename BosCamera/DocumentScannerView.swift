//
//  DocumentScannerView.swift
//  BosCamera
//
//  Created by MsMacM on 2026/01/07.
//

import SwiftUI
import VisionKit

struct DocumentScannerView: UIViewControllerRepresentable {
    // MARK: - Configuration options
    var returnPDF: Bool = false
    var allowMultiplePages: Bool = true
    var enableManualCrop: Bool = false
    
    // MARK: - PDF output options
    var pdfFileName: String? = nil
    var pdfDirectory: URL? = nil

    // MARK: - Callbacks（コールバック関数）
    var didFinishWithImage: ((UIImage) -> Void)?
    var didFinishWithImages: (([UIImage]) -> Void)?
    var didFinishWithPDF: ((URL) -> Void)?
    var didCancel: (() -> Void)?
    var didFail: ((Error) -> Void)?

    // MARK: - Initializers

    /// Backward compatible initializer matching old signature
    init(
        didFinishWith: @escaping (UIImage) -> Void,
        didCancel: @escaping () -> Void
    ) {
        self.didFinishWithImage = didFinishWith
        self.didCancel = didCancel
    }

    /// Memberwise initializer with all options and callbacks optional
    init(
        returnPDF: Bool = false,
        allowMultiplePages: Bool = true,
        enableManualCrop: Bool = false,
        didFinishWithImage: ((UIImage) -> Void)? = nil,
        didFinishWithImages: (([UIImage]) -> Void)? = nil,
        didFinishWithPDF: ((URL) -> Void)? = nil,
        didCancel: (() -> Void)? = nil,
        didFail: ((Error) -> Void)? = nil,
        pdfFileName: String? = nil,
        pdfDirectory: URL? = nil
    ) {
        self.returnPDF = returnPDF
        self.allowMultiplePages = allowMultiplePages
        self.enableManualCrop = enableManualCrop
        self.didFinishWithImage = didFinishWithImage
        self.didFinishWithImages = didFinishWithImages
        self.didFinishWithPDF = didFinishWithPDF
        self.didCancel = didCancel
        self.didFail = didFail
        self.pdfFileName = pdfFileName
        self.pdfDirectory = pdfDirectory
    }

    // MARK: - UIViewControllerRepresentable

    func makeUIViewController(context: Context) -> VNDocumentCameraViewController {
        let scanner = VNDocumentCameraViewController()
        scanner.delegate = context.coordinator
        return scanner
    }

    func updateUIViewController(_ uiViewController: VNDocumentCameraViewController, context: Context) {
        // No update needed
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(parent: self)
    }

    // MARK: - Coordinator

    class Coordinator: NSObject, VNDocumentCameraViewControllerDelegate {
        var parent: DocumentScannerView

        init(parent: DocumentScannerView) {
            self.parent = parent
        }

        func documentCameraViewControllerDidCancel(_ controller: VNDocumentCameraViewController) {
            parent.didCancel?()
        }

        func documentCameraViewController(_ controller: VNDocumentCameraViewController, didFailWithError error: Error) {
            parent.didFail?(error)
        }

        func documentCameraViewController(_ controller: VNDocumentCameraViewController, didFinishWith scan: VNDocumentCameraScan) {
            var images: [UIImage] = []
            for i in 0..<scan.pageCount {
                let img = scan.imageOfPage(at: i)
                if parent.enableManualCrop {
                    // Simple center crop with ratio 0.9 for demonstration
                    images.append(parent.cropCenter(image: img, ratio: 0.9))
                } else {
                    images.append(img)
                }
            }

            if parent.returnPDF {
                do {
                    let pdfURL = try parent.renderPDF(from: images)
                    parent.didFinishWithPDF?(pdfURL)
                } catch {
                    parent.didFail?(error)
                }
            } else {
                if parent.allowMultiplePages && images.count > 1 {
                    parent.didFinishWithImages?(images)
                    if let first = images.first {
                        parent.didFinishWithImage?(first) // backward compatibility
                    }
                } else if let first = images.first {
                    parent.didFinishWithImage?(first)
                }
            }
        }
    }
}

// MARK: - Private Helpers

private extension DocumentScannerView {
    /// Render PDF from images, returns URL of the temp file
    func renderPDF(from images: [UIImage]) throws -> URL {
        let directory = pdfDirectory ?? FileManager.default.temporaryDirectory
        let baseName: String
        if let name = pdfFileName, !name.isEmpty {
            baseName = name
        } else {
            baseName = "scan_\(UUID().uuidString)"
        }
        let finalName: String
        if baseName.lowercased().hasSuffix(".pdf") {
            finalName = baseName
        } else {
            finalName = baseName + ".pdf"
        }
        let destURL = directory.appendingPathComponent(finalName)

        let firstImage = images[0]
        let pageRect = CGRect(origin: .zero, size: firstImage.size)
        let format = UIGraphicsPDFRendererFormat()
        let renderer = UIGraphicsPDFRenderer(bounds: pageRect, format: format)

        try renderer.writePDF(to: destURL) { context in
            for img in images {
                context.beginPage()
                img.draw(in: CGRect(origin: .zero, size: img.size))
            }
        }

        return destURL
    }

    /// Crop the center area of the image with a given ratio (0..1)
    func cropCenter(image: UIImage, ratio: CGFloat) -> UIImage {
        let cgImage = image.cgImage!
        let width = CGFloat(cgImage.width)
        let height = CGFloat(cgImage.height)

        let cropWidth = width * ratio
        let cropHeight = height * ratio
        let originX = (width - cropWidth) / 2.0
        let originY = (height - cropHeight) / 2.0

        let cropRect = CGRect(x: originX, y: originY, width: cropWidth, height: cropHeight)
        guard let croppedCgImage = cgImage.cropping(to: cropRect) else { return image }

        return UIImage(cgImage: croppedCgImage, scale: image.scale, orientation: image.imageOrientation)
    }
}
