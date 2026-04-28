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
    var enableDewarping: Bool = false // 追加
    
    // MARK: - PDF output options
    var pdfFileName: String? = nil
    var pdfDirectory: URL? = nil

    // MARK: - Callbacks
    var didFinishWithImage: ((UIImage) -> Void)?
    var didFinishWithImages: (([UIImage]) -> Void)?
    var didFinishWithPDF: ((URL) -> Void)?
    var didCancel: (() -> Void)?
    var didFail: ((Error) -> Void)?

    // MARK: - Initializers

    init(
        didFinishWith: @escaping (UIImage) -> Void,
        didCancel: @escaping () -> Void
    ) {
        self.didFinishWithImage = didFinishWith
        self.didCancel = didCancel
    }

    init(
        returnPDF: Bool = false,
        allowMultiplePages: Bool = true,
        enableManualCrop: Bool = false,
        enableDewarping: Bool = false, // 追加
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
        self.enableDewarping = enableDewarping // 追加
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
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(parent: self)
    }

    // MARK: - Coordinator

    class Coordinator: NSObject, VNDocumentCameraViewControllerDelegate {
        var parent: DocumentScannerView
        private let detector = TextDetector()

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
            let group = DispatchGroup()

            for i in 0..<scan.pageCount {
                let img = scan.imageOfPage(at: i)
                var processedImg = img
                
                if parent.enableManualCrop {
                    processedImg = parent.cropCenter(image: processedImg, ratio: 0.9)
                }
                
                if parent.enableDewarping {
                    // デワーピングが必要な場合、非同期で解析と補正を行う
                    group.enter()
                    detector.estimateCurvature(in: processedImg) { curve in
                        if let curve = curve {
                            processedImg = ImageDewarper.shared.dewarp(image: processedImg, curve: curve)
                        }
                        images.append(processedImg)
                        group.leave()
                    }
                } else {
                    images.append(processedImg)
                }
            }

            group.notify(queue: .main) {
                self.complete(with: images)
            }
        }
        
        private func complete(with images: [UIImage]) {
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
                        parent.didFinishWithImage?(first)
                    }
                } else if let first = images.first {
                    parent.didFinishWithImage?(first)
                }
            }
        }
    }
}

private extension DocumentScannerView {
    func renderPDF(from images: [UIImage]) throws -> URL {
        let directory = pdfDirectory ?? FileManager.default.temporaryDirectory
        let baseName = (pdfFileName?.isEmpty ?? true) ? "scan_\(UUID().uuidString)" : pdfFileName!
        let finalName = baseName.lowercased().hasSuffix(".pdf") ? baseName : baseName + ".pdf"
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

    func cropCenter(image: UIImage, ratio: CGFloat) -> UIImage {
        guard let cgImage = image.cgImage else { return image }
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
