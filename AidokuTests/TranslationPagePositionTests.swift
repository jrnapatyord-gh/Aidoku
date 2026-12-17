@testable import Aidoku
import Foundation
import Testing

@Suite struct TranslationPagePositionTests {
    @Test func preservesRelativePositionAcrossDifferentLengths() {
        let thai = [NSRange(location: 0, length: 20), NSRange(location: 20, length: 20),
                    NSRange(location: 40, length: 20), NSRange(location: 60, length: 20),
                    NSRange(location: 80, length: 20)]
        let english = [NSRange(location: 0, length: 25), NSRange(location: 25, length: 25),
                       NSRange(location: 50, length: 25), NSRange(location: 75, length: 25)]
        #expect(TranslationPagePosition.targetIndex(currentOffset: 50, oldLength: 100, newPages: thai) == 2)
        #expect(TranslationPagePosition.targetIndex(currentOffset: 40, oldLength: 100, newPages: english) == 1)
    }

    @Test func firstAndLastPagesStayNearTheirEnds() {
        let pages = [NSRange(location: 0, length: 20), NSRange(location: 20, length: 20),
                     NSRange(location: 40, length: 20), NSRange(location: 60, length: 20),
                     NSRange(location: 80, length: 20)]
        #expect(TranslationPagePosition.targetIndex(currentOffset: 0, oldLength: 80, newPages: pages) == 0)
        #expect(TranslationPagePosition.targetIndex(currentOffset: 75, oldLength: 80, newPages: pages) == 4)
    }

    @Test func singleOrEmptyChaptersDoNotDivideByZero() {
        let one = [NSRange(location: 0, length: 15)]
        #expect(TranslationPagePosition.targetIndex(currentOffset: 0, oldLength: 0, newPages: one) == 0)
        #expect(TranslationPagePosition.targetIndex(currentOffset: 10, oldLength: 20, newPages: []) == 0)
    }
}
