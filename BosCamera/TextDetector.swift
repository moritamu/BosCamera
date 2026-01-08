//
//  TextDetector.swift
//  BosCamera
//
//  Created by MsMacM on 2026/01/08.
//

import SwiftUI
import Vision

class TextDetector {
    func findTextRects(in image: UIImage, completion: @escaping([CGRect]) -> Void) {
        guard let cgImage = image.cgImage else { return }
        let request = VNRecognizeTextRequest { request, error in
            guard let observations = request.results as? [VNRecognizedTextObservation] else { return }
            let rects = observations.map { $0.boundingBox }
            completion(rects)
        }
        request.recognitionLanguages = ["ja-JP","en-US"]
        let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
        do {
            try handler.perform([request])
        } catch {
            print("Text detection failed with error: \(error)")
            completion([])
        }
    }
}
