import Messages
import UIKit

/// Читает стикеры из общей App Group и отдаёт их браузеру стикеров.
final class StickerBrowserDataSource: NSObject, MSStickerBrowserViewDataSource {
    private(set) var stickers: [MSSticker] = []

    func reload() {
        stickers = StickerStore.shared.load().compactMap { item in
            guard let url = StickerStore.shared.fileURL(for: item) else { return nil }
            return try? MSSticker(contentsOfFileURL: url, localizedDescription: "Стикер")
        }
    }

    func numberOfStickers(in stickerBrowserView: MSStickerBrowserView) -> Int {
        stickers.count
    }

    func stickerBrowserView(_ stickerBrowserView: MSStickerBrowserView, stickerAt index: Int) -> MSSticker {
        stickers[index]
    }
}

@objc(MessagesViewController)
final class MessagesViewController: MSMessagesAppViewController {
    private let dataSource = StickerBrowserDataSource()

    override func viewDidLoad() {
        super.viewDidLoad()
        let browser = MSStickerBrowserViewController(stickerSize: .regular)
        browser.dataSource = dataSource

        addChild(browser)
        browser.view.frame = view.bounds
        browser.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.addSubview(browser.view)
        browser.didMove(toParent: self)
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        dataSource.reload()
    }

    override func didBecomeActive(with conversation: MSConversation) {
        super.didBecomeActive(with: conversation)
        dataSource.reload()
    }
}
