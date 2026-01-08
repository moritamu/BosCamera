//
//  ContentView.swift
//  BosCamera
//
//  Created by MsMacM on 2026/01/07.
//

import SwiftUI

struct ContentView: View {
    @State private var scannedImage: UIImage?
    @State private var isShowingScanner: Bool = false

    var body: some View {
        VStack( spacing: 20) {
            if let image = scannedImage {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .frame(maxHeight: 400)
                Text("本のスキャンに成功しました")
            } else {
                ContentUnavailableView("スキャナーを起動して\n本を撮影して下さい", systemImage: "book.fill")
            }

            Button("カメラで本を撮る") {
                isShowingScanner = true
            }
            .buttonStyle(.borderedProminent)
        }
        .sheet(isPresented: $isShowingScanner) {
            DocumentScannerView(didFinishWith:  { image in
                self.scannedImage = image
                self.isShowingScanner = false
            }, didCancel: {
                self.isShowingScanner = false
            })
        }
    }
}

#Preview {
    ContentView()
}
