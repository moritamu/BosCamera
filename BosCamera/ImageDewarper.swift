import UIKit
import CoreImage
import CoreImage.CIFilterBuiltins

class ImageDewarper {
    static let shared = ImageDewarper()
    private let context = CIContext()

    /// 推定された湾曲データを用いて画像を補正します
    func dewarp(image: UIImage, curve: TextLineCurve) -> UIImage {
        guard let ciImage = CIImage(image: image) else { return image }
        
        // 簡易的なメッシュ変形: 画像を垂直な短冊に切り出し、上下にずらして合成します
        // 本来は CIWarpKernel が理想ですが、ここでは標準的な API で実現可能な手法をとります
        let width = image.size.width
        let height = image.size.height
        let sectionCount = curve.offsets.count
        let sectionWidth = width / CGFloat(sectionCount)

        UIGraphicsBeginImageContextWithOptions(image.size, false, image.scale)
        
        for i in 0..<sectionCount {
            let offset = curve.offsets[i] * height // 正規化されたズレをピクセルに変換
            let rect = CGRect(x: CGFloat(i) * sectionWidth, y: 0, width: sectionWidth, height: height)
            
            // 各セクションを逆方向にずらして描画
            let drawRect = rect.offsetBy(dx: 0, dy: -offset)
            
            if let croppedCgImage = image.cgImage?.cropping(to: rect) {
                UIImage(cgImage: croppedCgImage).draw(in: drawRect)
            }
        }

        let correctedImage = UIGraphicsGetImageFromCurrentImageContext()
        UIGraphicsEndImageContext()

        return correctedImage ?? image
    }
}
