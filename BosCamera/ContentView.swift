//
//  ContentView.swift
//  BosCamera
//
//  Created by MsMacM on 2026/01/07.
//

import SwiftUI

struct ContentView: View {
    @State private var scannedImage: UIImage?
    @State private var scannedImages: [UIImage] = []
    @State private var scannedPDFURL: URL?
    @State private var isShowingScanner: Bool = false
    @State private var returnPDF: Bool = false
    @State private var allowMultiplePages: Bool = true
    @State private var enableManualCrop: Bool = false
    @State private var lastErrorMessage: String?

    var body: some View {
        VStack(spacing: 20) {
            if let pdfURL = scannedPDFURL {
                Text("PDF を作成しました")
                Text(pdfURL.lastPathComponent)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                Button("PDFを共有") {
                    // Share sheet using UIActivityViewController via ShareLink (iOS 16+)
                }
                .disabled(scannedPDFURL == nil)
            } else if !scannedImages.isEmpty {
                TabView {
                    ForEach(Array(scannedImages.enumerated()), id: \.offset) { idx, img in
                        Image(uiImage: img)
                            .resizable()
                            .scaledToFit()
                            .frame(maxHeight: 400)
                            .overlay(alignment: .topTrailing) {
                                Text("\(idx+1)/\(scannedImages.count)")
                                    .padding(6)
                                    .background(.ultraThinMaterial, in: Capsule())
                                    .padding(8)
                            }
                    }
                }
                .tabViewStyle(.page)
                if scannedImages.count == 1 {
                    Text("本のスキャンに成功しました（1ページ）")
                } else {
                    Text("本のスキャンに成功しました（\(scannedImages.count)ページ）")
                }
            } else if let image = scannedImage {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .frame(maxHeight: 400)
                Text("本のスキャンに成功しました")
            } else {
                ContentUnavailableView("下のボタンを押して\n本を撮影して下さい", systemImage: "book.fill")
            }
            
            if let msg = lastErrorMessage {
                Text(msg)
                    .foregroundStyle(.red)
                    .font(.footnote)
            }
            
            Toggle("PDFで保存", isOn: $returnPDF)
            Toggle("複数ページを許可", isOn: $allowMultiplePages)
            Toggle("手動トリミング(簡易)", isOn: $enableManualCrop)
                .tint(.blue)
            
            Button("カメラで本を撮る") {
                // Reset outputs
                scannedImage = nil
                scannedImages = []
                scannedPDFURL = nil
                lastErrorMessage = nil
                isShowingScanner = true
            }
            .buttonStyle(.borderedProminent)
        }
        .sheet(isPresented: $isShowingScanner) {
            DocumentScannerView(
                returnPDF: returnPDF,
                allowMultiplePages: allowMultiplePages,
                enableManualCrop: enableManualCrop,
                didFinishWithImage: { image in
                    self.scannedImage = image
                    self.isShowingScanner = false
                },
                didFinishWithImages: { images in
                    self.scannedImages = images
                    self.isShowingScanner = false
                },
                didFinishWithPDF: { url in
                    self.scannedPDFURL = url
                    self.isShowingScanner = false
                },
                didCancel: {
                    self.isShowingScanner = false
                },
                didFail: { error in
                    self.lastErrorMessage = error.localizedDescription
                    self.isShowingScanner = false
                }
            )
        }
    }
}

#Preview {
    ContentView()
}
