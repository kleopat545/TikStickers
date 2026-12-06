import Foundation
import UIKit

struct StickerItem: Codable, Identifiable, Equatable {
    let id: UUID
    let fileName: String
    let addedAt: Date
}

/// Общее хранилище стикеров в App Group. Одно и то же используют
/// основное приложение, Share Extension и iMessage-расширение.
final class StickerStore {
    static let shared = StickerStore()
    private init() {}

    private var containerURL: URL? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: SharedConstants.appGroupID)
    }

    private var stickersDirectory: URL? {
        containerURL?.appendingPathComponent(SharedConstants.stickersDirectoryName, isDirectory: true)
    }

    private var metadataURL: URL? {
        containerURL?.appendingPathComponent(SharedConstants.metadataFileName)
    }

    // MARK: - Чтение

    func load() -> [StickerItem] {
        guard let url = metadataURL,
              let data = try? Data(contentsOf: url),
              let items = try? JSONDecoder().decode([StickerItem].self, from: data)
        else { return [] }
        return items.sorted { $0.addedAt < $1.addedAt }
    }

    func fileURL(for item: StickerItem) -> URL? {
        stickersDirectory?.appendingPathComponent(item.fileName)
    }

    // MARK: - Запись

    /// Сохраняет UIImage как стикер (перекодирует в PNG <= 500KB).
    @discardableResult
    func add(image: UIImage) -> StickerItem? {
        guard let data = StickerProcessor.makeStickerData(from: image) else { return nil }
        return saveFile(data: data, ext: "png")
    }

    /// Сохраняет сырые данные: GIF/APNG <= 500KB пишем как есть
    /// (чтобы сохранить анимацию), остальное перекодируем.
    @discardableResult
    func add(imageData data: Data) -> StickerItem? {
        if StickerProcessor.isAnimatedData(data), data.count <= StickerProcessor.maxFileBytes {
            return saveFile(data: data, ext: StickerProcessor.isGIF(data) ? "gif" : "png")
        }
        guard let image = UIImage(data: data) else { return nil }
        return add(image: image)
    }

    func remove(_ item: StickerItem) {
        if let url = fileURL(for: item) {
            try? FileManager.default.removeItem(at: url)
        }
        var items = load()
        items.removeAll { $0.id == item.id }
        persist(items)
    }

    // MARK: - Private

    private func saveFile(data: Data, ext: String) -> StickerItem? {
        guard let dir = stickersDirectory else { return nil }
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)

        let item = StickerItem(id: UUID(), fileName: "\(UUID().uuidString).\(ext)", addedAt: Date())
        do {
            try data.write(to: dir.appendingPathComponent(item.fileName), options: .atomic)
        } catch {
            return nil
        }

        var items = load()
        items.append(item)
        persist(items)
        return item
    }

    private func persist(_ items: [StickerItem]) {
        guard let url = metadataURL,
              let data = try? JSONEncoder().encode(items) else { return }
        try? data.write(to: url, options: .atomic)
    }
}
