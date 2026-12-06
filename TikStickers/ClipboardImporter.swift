import UIKit

/// Импорт из буфера обмена.
/// Нюанс iOS 16+: чтение буфера всегда показывает системный запрос,
/// поэтому автоматически мы только ПРОВЕРЯЕМ наличие картинки
/// (hasImages не вызывает запрос), а читаем по нажатию кнопки.
enum ClipboardImporter {
    private static let gifType = "com.compuserve.gif"

    static var hasImage: Bool {
        UIPasteboard.general.hasImages
    }

    /// Возвращает число добавленных стикеров. Вызывает системный запрос на вставку —
    /// вызывать только по действию пользователя.
    @discardableResult
    static func importFromPasteboard() -> Int {
        let pasteboard = UIPasteboard.general

        // Сначала пробуем вытащить GIF как данные — чтобы сохранить анимацию.
        if let gifData = pasteboard.data(forPasteboardType: gifType),
           StickerStore.shared.add(imageData: gifData) != nil {
            return 1
        }

        guard let images = pasteboard.images, !images.isEmpty else { return 0 }
        var imported = 0
        for image in images where StickerStore.shared.add(image: image) != nil {
            imported += 1
        }
        return imported
    }
}
