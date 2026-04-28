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
    @State private var returnPDF: Bool = true
    @State private var allowMultiplePages: Bool = true
    @State private var enableManualCrop: Bool = false
    @State private var enableDewarping: Bool = true // 追加: 本の曲がり補正
    @State private var lastErrorMessage: String?
    
    @State private var pdfBaseFileName: String = "BookScan"
    @State private var saveToDocuments: Bool = true

    var body: some View {
        VStack(spacing: 20) {
            if let pdfURL = scannedPDFURL {
                Text("PDF を作成しました")
                Text(pdfURL.lastPathComponent)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                ShareLink(item: pdfURL) {
                    Label("PDFを共有", systemImage: "square.and.arrow.up")
                }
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
            } else if let image = scannedImage {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .frame(maxHeight: 400)
            } else {
                ContentUnavailableView("下のボタンを押して\n本を撮影して下さい", systemImage: "book.fill")
            }
            
            if let msg = lastErrorMessage {
                Text(msg).foregroundStyle(.red).font(.footnote)
            }
            
            VStack {
                Toggle("PDFで保存", isOn: $returnPDF)
                Toggle("複数ページを許可", isOn: $allowMultiplePages)
                Toggle("本の曲がりを補正", isOn: $enableDewarping) // 追加
                    .tint(.green)
                Toggle("手動トリミング(簡易)", isOn: $enableManualCrop)
                    .tint(.blue)
            }
            .padding(.horizontal)

            HStack {
                Text("PDFファイル名")
                TextField("BookScan", text: $pdfBaseFileName)
                    .textFieldStyle(.roundedBorder)
            }
            .padding(.horizontal)

            Toggle("保存先をDocumentsにする", isOn: $saveToDocuments)
                .tint(.blue)
            
            Button("カメラで本を撮る") {
                scannedImage = nil
                scannedImages = []
                scannedPDFURL = nil
                lastErrorMessage = nil
                isShowingScanner = true
            }
            .buttonStyle(.borderedProminent)
        }
        .sheet(isPresented: $isShowingScanner) {
            let directory: URL = saveToDocuments ? FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first! : FileManager.default.temporaryDirectory
            
            DocumentScannerView(
                returnPDF: returnPDF,
                allowMultiplePages: allowMultiplePages,
                enableManualCrop: enableManualCrop,
                enableDewarping: enableDewarping, // 渡す
                didFinishWithImage: { self.scannedImage = $0; self.isShowingScanner = false },
                didFinishWithImages: { self.scannedImages = $0; self.isShowingScanner = false },
                didFinishWithPDF: { self.scannedPDFURL = $0; self.isShowingScanner = false },
                didCancel: { self.isShowingScanner = false },
                didFail: { self.lastErrorMessage = $0.localizedDescription; self.isShowingScanner = false },
                pdfFileName: pdfBaseFileName,
                pdfDirectory: directory
            )
        }
    }
}
