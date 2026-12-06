import Foundation
import Photos
import UIKit

/// Автоимпорт новых «стикероподобных» картинок из Фото.
/// Эвристика: стикеры из TikTok сохраняются как PNG/GIF (прозрачность/анимация),
/// обычные фотографии — как JPEG/HEIC, поэтому берём только PNG и GIF,
/// добавленные после последней проверки.
enum PhotoImporter {
    private static let lastScanKey = "lastPhotoScanDate"

    static func requestAuthorization() async -> PHAuthorizationStatus {
        await PHPhotoLibrary.requestAuthorization(for: .readWrite)
    }

    /// Возвращает число добавленных стикеров.
    static func importNewPhotos() async -> Int {
        let status = await requestAuthorization()
        guard status == .authorized || status == .limited else { return 0 }

        let defaults = UserDefaults.standard
        // Первый запуск: не тащим всю историю галереи, начинаем «с нуля».
        guard let lastScan = defaults.object(forKey: lastScanKey) as? Date else {
            defaults.set(Date(), forKey: lastScanKey)
            return 0
        }

        let options = PHFetchOptions()
        options.predicate = NSPredicate(format: "creationDate > %@", lastScan as NSDate)
        options.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: true)]

        let assets = PHAsset.fetchAssets(with: .image, options: options)
        var imported = 0

        let requestOptions = PHImageRequestOptions()
        requestOptions.isSynchronous = true
        requestOptions.deliveryMode = .highQualityFormat
        requestOptions.isNetworkAccessAllowed = true

        for index in 0..<assets.count {
            let asset = assets.object(at: index)
            guard isStickerLike(asset) else { continue }

            var gotData: Data?
            PHImageManager.default().requestImageDataAndOrientation(for: asset, options: requestOptions) { data, _, _, _ in
                gotData = data
            }
            if let data = gotData, StickerStore.shared.add(imageData: data) != nil {
                imported += 1
            }
        }

        defaults.set(Date(), forKey: lastScanKey)
        return imported
    }

    private static func isStickerLike(_ asset: PHAsset) -> Bool {
        guard let resource = PHAssetResource.assetResources(for: asset).first else { return false }
        let uti = resource.uniformTypeIdentifier.lowercased()
        return uti.contains("png") || uti.contains("gif")
    }
}
