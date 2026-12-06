import UIKit

/// Приводит изображение к требованиям iMessage-стикеров:
/// формат PNG/APNG/GIF/JPEG, размер файла <= 500KB, сторона <= 618px (large, @3x).
enum StickerProcessor {
    static let maxFileBytes = 500_000
    static let maxSidePx: CGFloat = 618

    static func isGIF(_ data: Data) -> Bool {
        data.count > 6 && data.starts(with: [0x47, 0x49, 0x46, 0x38]) // "GIF8"
    }

    static func isAPNG(_ data: Data) -> Bool {
        let pngSignature: [UInt8] = [0x89, 0x50, 0x4E, 0x47]
        guard data.count > 40, data.starts(with: pngSignature) else { return false }
        return data.prefix(64).range(of: Data("acTL".utf8)) != nil
    }

    static func isAnimatedData(_ data: Data) -> Bool {
        isGIF(data) || isAPNG(data)
    }

    /// PNG со стороной <= maxSidePx и прозрачным фоном. Если файл всё ещё
    /// больше 500KB — рекурсивно уменьшаем сторону; в крайнем случае JPEG.
    static func makeStickerData(from image: UIImage, maxSide: CGFloat = maxSidePx) -> Data? {
        let scale = min(maxSide / image.size.width, maxSide / image.size.height, 1)
        let targetSize = CGSize(width: floor(image.size.width * scale),
                                height: floor(image.size.height * scale))
        guard targetSize.width > 0, targetSize.height > 0 else { return nil }

        let format = UIGraphicsImageRendererFormat()
        format.opaque = false
        let rendered = UIGraphicsImageRenderer(size: targetSize, format: format).image { _ in
            image.draw(in: CGRect(origin: .zero, size: targetSize))
        }

        if let png = rendered.pngData(), png.count <= maxFileBytes {
            return png
        }
        if maxSide > 300 {
            return makeStickerData(from: image, maxSide: maxSide / 1.5)
        }
        return rendered.jpegData(compressionQuality: 0.85)
    }
}
