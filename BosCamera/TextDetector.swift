//
//  TextDetector.swift
//  BosCamera
//
//  Created by MsMacM on 2026/01/08.
//

import SwiftUI
import Vision
import CoreImage

struct TextLineCurve {
    /// 0.0 (左端) から 1.0 (右端) までの各地点での、垂直方向のズレ（正規化された値）
    var offsets: [CGFloat]
}

class TextDetector {
    private let context = CIContext()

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

    /// 画像内の文字の並びから、ページの湾曲率を推定します
    func estimateCurvature(in image: UIImage, completion: @escaping (TextLineCurve?) -> Void) {
        guard let cgImage = image.cgImage else {
            completion(nil)
            return
        }

        let request = VNRecognizeTextRequest { request, error in
            guard let observations = request.results as? [VNRecognizedTextObservation], !observations.isEmpty else {
                completion(nil)
                return
            }

            // ページを水平方向に10分割して、各セクションでのテキストの平均的な高さを計測
            let sections = 20
            var verticalOffsets = Array(repeating: [CGFloat](), count: sections)

            for observation in observations {
                // 各テキスト行の中心点を取得
                let midY = observation.boundingBox.midY
                let midX = observation.boundingBox.midX
                let sectionIndex = Int(midX * CGFloat(sections))
                if sectionIndex >= 0 && sectionIndex < sections {
                    verticalOffsets[sectionIndex].append(midY)
                }
            }

            // 各セクションの平均を出し、基準値（中央付近など）からの差分を計算
            let averages = verticalOffsets.map { offsets -> CGFloat in
                offsets.isEmpty ? 0.5 : offsets.reduce(0, +) / CGFloat(offsets.count)
            }
            
            // 左右の端を基準にした相対的なズレを算出
            let baseline = (averages.first! + averages.last!) / 2.0
            let normalizedOffsets = averages.map { $0 - baseline }

            completion(TextLineCurve(offsets: normalizedOffsets))
        }

        request.recognitionLevel = .accurate
        let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
        try? handler.perform([request])
    }
}
