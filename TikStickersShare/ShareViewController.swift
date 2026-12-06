import UIKit
import UniformTypeIdentifiers

/// Принимает картинки из меню «Поделиться» (в т.ч. из TikTok)
/// и складывает их в общую App Group — дальше их видно в приложении
/// и в стикер-панели Сообщений.
@objc(ShareViewController)
final class ShareViewController: UIViewController {
    private let statusLabel = UILabel()
    private var didFinish = false

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground

        statusLabel.text = "Сохраняю стикер…"
        statusLabel.font = .preferredFont(forTextStyle: .headline)
        statusLabel.textAlignment = .center
        statusLabel.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(statusLabel)
        NSLayoutConstraint.activate([
            statusLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            statusLabel.centerYAnchor.constraint(equalTo: view.centerYAnchor),
        ])

        importAttachments()
    }

    private func importAttachments() {
        guard let items = extensionContext?.inputItems as? [NSExtensionItem] else {
            finish()
            return
        }

        let group = DispatchGroup()
        let lock = NSLock()
        var saved = 0

        for item in items {
            for provider in item.attachments ?? [] {
                let typeID: String?
                if provider.hasItemConformingToTypeIdentifier(UTType.image.identifier) {
                    typeID = UTType.image.identifier
                } else if provider.hasItemConformingToTypeIdentifier(UTType.data.identifier) {
                    typeID = UTType.data.identifier
                } else {
                    typeID = nil
                }
                guard let typeID else { continue }

                group.enter()
                provider.loadItem(forTypeIdentifier: typeID) { object, _ in
                    defer { group.leave() }
                    var data: Data?
                    switch object {
                    case let d as Data:
                        data = d
                    case let url as URL:
                        data = try? Data(contentsOf: url)
                    case let image as UIImage:
                        data = image.pngData()
                    default:
                        break
                    }
                    if let data, StickerStore.shared.add(imageData: data) != nil {
                        lock.lock()
                        saved += 1
                        lock.unlock()
                    }
                }
            }
        }

        group.notify(queue: .main) { [weak self] in
            guard let self else { return }
            self.statusLabel.text = saved > 0
                ? "Добавлено стикеров: \(saved)"
                : "Не удалось прочитать картинку"
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
                self.finish()
            }
        }
    }

    private func finish() {
        guard !didFinish else { return }
        didFinish = true
        extensionContext?.completeRequest(returningItems: nil)
    }
}
