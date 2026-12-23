import AppKit
import CoreText
import XCTest
@testable import LoomCore

final class TextMeasureNativeParityTests: XCTestCase {
    func testRunFontsCaretsAndClusterMetricsMatchCoreText() throws {
        let font = LoomTextMeasure.font(.int(19))
        let cases: [(String, CGFloat, Int?)] = [
            ("office e\u{301} 👩🏽‍💻  ", 900, nil),
            ("abc אבג def", 900, nil),
            ("مرحبا hello", 900, nil),
            ("office 🙂 more words to truncate", 92, 1),
        ]
        var sawToken = false
        for (text, width, limit) in cases {
            let source = text as NSString
            let shaped = try XCTUnwrap(LoomTextMeasure.shape(text, font: font, maxWidth: width, lineLimit: limit))
            let clusters = LoomTextMeasure.clusters(text, font: font, maxWidth: width, lineLimit: limit)
            XCTAssertFalse(clusters.isEmpty, text)
            let nativeLine = LoomTypesetter.line(text)
            let nativeRuns = CTLineGetGlyphRuns(nativeLine) as? [CTRun] ?? []
            XCTAssertEqual(LoomTextMeasure.glyphCount(text), CTLineGetGlyphCount(nativeLine), text)
            XCTAssertEqual(LoomTextMeasure.rightToLeft(text), nativeRuns.first.map { CTRunGetStatus($0).contains(.rightToLeft) } ?? false, text)
            for cluster in clusters {
                let line = shaped.lines[cluster.line]
                var ascent: CGFloat = 0, descent: CGFloat = 0
                _ = CTLineGetTypographicBounds(line, &ascent, &descent, nil)
                XCTAssertEqual(cluster.lineAscent, ascent, accuracy: 0.001, text)
                XCTAssertEqual(cluster.lineDescent, descent, accuracy: 0.001, text)
                var first = 0
                let runs = CTLineGetGlyphRuns(line) as? [CTRun] ?? []
                let run = try XCTUnwrap(runs.first {
                    let limit = first + CTRunGetGlyphCount($0)
                    defer { first = limit }
                    return (first..<limit).contains(cluster.glyphIndex)
                })
                let nativeFont = try XCTUnwrap((CTRunGetAttributes(run) as NSDictionary)[kCTFontAttributeName] as? NSFont)
                XCTAssertEqual(cluster.fontName, nativeFont.fontName, text)
                XCTAssertEqual(cluster.fontSize, nativeFont.pointSize, accuracy: 0.001, text)
                if cluster.token {
                    sawToken = true
                    XCTAssertEqual(cluster.location, -1)
                    XCTAssertEqual(cluster.caretEnd, cluster.x + cluster.advance, accuracy: 0.001)
                } else {
                    let range = NSRange(location: cluster.location, length: cluster.length)
                    XCTAssertEqual(cluster.text, source.substring(with: range), text)
                    XCTAssertEqual(cluster.caret, CTLineGetOffsetForStringIndex(line, range.location, nil), accuracy: 0.001, text)
                    XCTAssertEqual(cluster.caretEnd, CTLineGetOffsetForStringIndex(line, NSMaxRange(range), nil), accuracy: 0.001, text)
                }
            }
        }
        XCTAssertTrue(sawToken)
    }

    func testLogicalInkUsesGlyphPathBounds() {
        let font = LoomTextMeasure.font(.int(19))
        for text in ["office", "A🙂", "אב", "   "] {
            let line = LoomTypesetter.line(text, font: font)
            let bounds = CTLineGetBoundsWithOptions(line, .useGlyphPathBounds)
            let expected: Value = bounds.isNull || bounds.isEmpty ? .null : .list([
                .double(Double(bounds.minX)), .double(Double(-bounds.maxY)), .double(Double(bounds.width)), .double(Double(bounds.height)),
            ])
            XCTAssertEqual(LoomTextMeasure.ink(text, font: .int(19), scale: .null), expected, text)
        }
    }
}
