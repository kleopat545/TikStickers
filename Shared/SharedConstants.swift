import Foundation

enum SharedConstants {
    /// App Group — общая папка между приложением и расширениями.
    /// ВАЖНО: должен совпадать с ID в .entitlements всех трёх таргетов.
    /// Замените com.example на свой префикс bundle ID.
    static let appGroupID = "group.com.example.tikstickers"
    static let stickersDirectoryName = "Stickers"
    static let metadataFileName = "stickers.json"
}
