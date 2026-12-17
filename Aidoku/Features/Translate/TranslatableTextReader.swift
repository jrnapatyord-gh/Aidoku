//
//  TranslatableTextReader.swift
//  Aidoku
//

import Foundation

/// A text reader that can swap a chapter's text for a translation and back.
@MainActor
protocol TranslatableTextReader: AnyObject {
    /// Source text of the chapter, or nil if it isn't loaded as plain text.
    func originalText(chapterKey: String) -> String?
    func isShowingTranslation(chapterKey: String) -> Bool
    /// Pass nil to restore the original text.
    func setTranslation(_ text: String?, chapterKey: String)
}

extension TranslatableTextReader {
    /// Joins text pages, skipping the paged reader's "page" placeholders.
    static func joinedText(_ pages: [Page]) -> String? {
        let texts = pages.compactMap(\.text).filter { $0 != "page" && !$0.isEmpty }
        return texts.isEmpty ? nil : texts.joined(separator: "\n\n")
    }
}
