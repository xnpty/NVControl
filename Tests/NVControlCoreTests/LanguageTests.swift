import XCTest
@testable import NVControlCore

final class LanguageTests: XCTestCase {
    func testEnglishFallbackAndRememberedLanguages() {
        XCTAssertEqual(AppLanguage.resolve(nil), .en)
        XCTAssertEqual(AppLanguage.resolve("unknown"), .en)
        for language in AppLanguage.allCases {
            XCTAssertEqual(AppLanguage.resolve(language.rawValue), language)
        }
        XCTAssertEqual(AppLanguage.resolve("ru").displayName, "Русский")
    }

    func testRussianCoverageAndFormatting() {
        let ru = RussianStrings.table
        XCTAssertEqual(Set(ru.keys), Set(BanglaStrings.table.keys))
        XCTAssertEqual(ru.count, RussianStrings.interface.count + RussianStrings.settings.count)
        for (source, translation) in ru {
            XCTAssertFalse(translation.isEmpty)
            // Interpolated text may be reordered. printf arguments must retain their order.
            func slots(_ s: String) -> [String] { s.matches(of: /\{\d+\}/).map { String($0.output) }.sorted() }
            func formats(_ s: String) -> [String] { s.matches(of: /%(?:\.\d+)?[dfs%@]/).map { String($0.output) } }
            XCTAssertEqual(slots(source), slots(translation), source)
            XCTAssertEqual(formats(source), formats(translation), source)
        }
        let update: LocalizedText = "Update v\("2.0") is available"
        XCTAssertEqual(update.translated(using: ru), "Доступна версия v2.0")
        XCTAssertEqual(ru["Basic"], "Основные")
    }
}
