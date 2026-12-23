import Foundation
import XCTest
@testable import LoomCore

final class MeasuredGlyphRunTests: XCTestCase {
    private func run(_ indices: [Int], x: [CGFloat], widths: [CGFloat]) -> LoomMeasuredGlyphRun {
        LoomMeasuredGlyphRun(indices: indices, positions: x.map { CGPoint(x: $0, y: 0) }, advances: widths.map { CGSize(width: $0, height: 0) })
    }

    func testVisualOrderIsIndependentOfUTF16RangesAndInk() {
        let run = run([3, 1, 0], x: [-1, 4, 8], widths: [5, 4, 6])
        let groups = Array(run.groups(in: "aאבג", runEnd: 4, token: false))
        XCTAssertEqual(groups.map { $0.0.location }, [3, 1, 0])
        XCTAssertEqual(groups.map { $0.1 }, [NSRange(location: 3, length: 1), NSRange(location: 1, length: 2), NSRange(location: 0, length: 1)])
        XCTAssertEqual(run.extent(of: 0..<3), LoomLineExtent(minX: -1, maxX: 14))
    }

    func testCombiningSequenceEmojiAndLigatureShareLogicalCharacters() {
        let run = run([0, 1, 2, 4, 6], x: [0, 1, 4, 9, 14], widths: [3, 1, 5, 5, 2])
        let groups = Array(run.groups(in: "e\u{301}🙂ffi", runEnd: 7, token: false))
        XCTAssertEqual(groups.map { $0.0.glyphs }, [0..<2, 2..<3, 3..<4, 4..<5])
        XCTAssertEqual(groups.map { $0.1.length }, [2, 2, 2, 1])
        XCTAssertEqual(run.extent(of: 0..<2), LoomLineExtent(minX: 0, maxX: 3))
    }

    func testATruncationTokenDoesNotConsumeSourceCharacters() throws {
        let run = run([4, 5], x: [0, 4], widths: [4, 3])
        let groups = Array(run.groups(in: "abcdef", runEnd: 6, token: true))
        XCTAssertEqual(groups.count, 1)
        let (group, range) = try XCTUnwrap(groups.first)
        XCTAssertEqual(group, LoomGlyphGroup(location: -1, glyphs: 0..<2))
        XCTAssertEqual(range, NSRange(location: -1, length: 0))
        XCTAssertEqual(run.extent(of: group.glyphs), LoomLineExtent(minX: 0, maxX: 7))
        XCTAssertTrue(Array(self.run([], x: [], widths: []).groups(in: "", runEnd: 0, token: true)).isEmpty)
    }
}
