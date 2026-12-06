import PhotosUI
import SwiftUI

struct ContentView: View {
    @State private var stickers: [StickerItem] = []
    @State private var pickedItems: [PhotosPickerItem] = []
    @State private var clipboardHasImage = false
    @State private var isEditing = false
    @State private var bannerText: String?

    private let store = StickerStore.shared
    private let columns = [GridItem(.adaptive(minimum: 96), spacing: 12)]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    hintCard

                    if clipboardHasImage {
                        Button {
                            importFromClipboard()
                        } label: {
                            Label("Вставить картинку из буфера обмена", systemImage: "doc.on.clipboard")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent)
                    }

                    if let bannerText {
                        Text(bannerText)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity)
                    }

                    if stickers.isEmpty {
                        ContentUnavailableView(
                            "Пока пусто",
                            systemImage: "face.smiling",
                            description: Text("Сохранённые стикеры появятся здесь и в Сообщениях")
                        )
                        .padding(.top, 60)
                    } else {
                        LazyVGrid(columns: columns, spacing: 12) {
                            ForEach(stickers) { item in
                                stickerCell(item)
                            }
                        }
                    }
                }
                .padding()
            }
            .navigationTitle("Мои стикеры")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    if !stickers.isEmpty {
                        Button(isEditing ? "Готово" : "Изм.") { isEditing.toggle() }
                    }
                }
                ToolbarItem(placement: .primaryAction) {
                    PhotosPicker(selection: $pickedItems, maxSelectionCount: 20, matching: .images) {
                        Image(systemName: "photo.badge.plus")
                    }
                }
            }
            .onAppear(perform: refresh)
            .task { await autoImportNewPhotos() }
            .onChange(of: pickedItems) { _, items in
                Task { await importPicked(items) }
            }
        }
    }

    private var hintCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Как добавить стикер из TikTok", systemImage: "info.circle")
                .font(.headline)
            Text("• Зажмите стикер в TikTok → «Поделиться» → выберите TT Стикеры\n• Или скопируйте стикер и нажмите кнопку вставки\n• Или сохраните в Фото — новые PNG/GIF подхватятся сами\n\nГде стикеры: Сообщения → (＋) → Стикеры")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(.quaternary, in: RoundedRectangle(cornerRadius: 12))
    }

    private func stickerCell(_ item: StickerItem) -> some View {
        ZStack(alignment: .topTrailing) {
            if let url = store.fileURL(for: item),
               let image = UIImage(contentsOfFile: url.path) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .frame(minHeight: 96)
            } else {
                Color.gray.opacity(0.15)
                    .frame(height: 96)
            }

            if isEditing {
                Button {
                    store.remove(item)
                    refresh()
                } label: {
                    Image(systemName: "minus.circle.fill")
                        .font(.title3)
                        .foregroundStyle(.red)
                        .background(.white, in: Circle())
                }
                .padding(4)
            }
        }
        .padding(6)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 10))
    }

    // MARK: - Actions

    private func refresh() {
        stickers = store.load()
        clipboardHasImage = ClipboardImporter.hasImage
    }

    private func autoImportNewPhotos() async {
        let count = await PhotoImporter.importNewPhotos()
        guard count > 0 else { return }
        refresh()
        showBanner("Автоматически добавлено из Фото: \(count)")
    }

    private func importPicked(_ items: [PhotosPickerItem]) async {
        var count = 0
        for item in items {
            if let data = try? await item.loadTransferable(type: Data.self),
               store.add(imageData: data) != nil {
                count += 1
            }
        }
        pickedItems = []
        refresh()
        if count > 0 { showBanner("Добавлено: \(count)") }
    }

    private func importFromClipboard() {
        let count = ClipboardImporter.importFromPasteboard()
        refresh()
        showBanner(count > 0 ? "Добавлено: \(count)" : "Не удалось прочитать картинку из буфера")
    }

    private func showBanner(_ text: String) {
        bannerText = text
        Task {
            try? await Task.sleep(for: .seconds(4))
            bannerText = nil
        }
    }
}
