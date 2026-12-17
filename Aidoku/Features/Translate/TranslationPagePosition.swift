import Foundation

enum TranslationPagePosition {
    static func targetIndex(currentOffset: Int, oldLength: Int, newPages: [NSRange]) -> Int {
        guard let last = newPages.last, oldLength > 0 else { return 0 }
        let progress = Double(max(0, min(currentOffset, oldLength))) / Double(oldLength)
        let target = Int(progress * Double(NSMaxRange(last)))
        return newPages.lastIndex { $0.location <= target } ?? 0
    }
}
