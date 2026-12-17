//
//  ReaderViewController+Translate.swift
//  Aidoku
//

import UIKit

extension ReaderViewController {
    func updateTranslateButton() {
        let textReader = reader as? TranslatableTextReader
        translateButton.isEnabled = textReader != nil && translationTask == nil
        let showing = textReader?.isShowingTranslation(chapterKey: chapter.key) == true
        translateButton.image = UIImage(systemName: showing ? "character.bubble.fill" : "character.bubble")
    }

    @objc func toggleTranslation() {
        guard let textReader = reader as? TranslatableTextReader, translationTask == nil else { return }
        let chapter = chapter
        if textReader.isShowingTranslation(chapterKey: chapter.key) {
            textReader.setTranslation(nil, chapterKey: chapter.key)
            updateTranslateButton()
            return
        }
        guard let text = textReader.originalText(chapterKey: chapter.key) else {
            presentAlert(title: "แปลไม่ได้", message: "ตอนนี้ยังโหลดเนื้อหาไม่เสร็จ หรือไม่ใช่ตอนแบบข้อความ")
            return
        }
        let request = TranslationRequest(
            sourceId: source?.key ?? manga.sourceKey,
            mangaKey: manga.key,
            mangaTitle: manga.title,
            chapterKey: chapter.key,
            chapterTitle: chapter.formattedTitle(),
            text: text
        )
        let spinner = UIActivityIndicatorView(style: .medium)
        spinner.startAnimating()
        let spinnerItem = UIBarButtonItem(customView: spinner)
        navigationItem.rightBarButtonItems?.replace(translateButton, with: spinnerItem)

        translationTask = Task { [weak self] in
            let result: Result<String, Error>
            do {
                result = .success(try await TranslationClient.fromSettings().translate(request))
            } catch {
                result = .failure(error)
            }
            guard let self else { return }
            translationTask = nil
            navigationItem.rightBarButtonItems?.replace(spinnerItem, with: translateButton)
            // drop the result if the user moved to another chapter meanwhile
            if case .success(let translated) = result, self.chapter.key == chapter.key {
                (reader as? TranslatableTextReader)?.setTranslation(translated, chapterKey: chapter.key)
            } else if case .failure(let error) = result {
                presentAlert(title: "แปลไม่สำเร็จ", message: error.localizedDescription)
            }
            updateTranslateButton()
        }
    }
}

private extension Array where Element == UIBarButtonItem {
    mutating func replace(_ item: UIBarButtonItem, with newItem: UIBarButtonItem) {
        if let index = firstIndex(of: item) {
            self[index] = newItem
        }
    }
}
