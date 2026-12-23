import Foundation

struct LoomMeasuredGlyphRun {
    let indices: [Int]
    let positions: [CGPoint]
    let advances: [CGSize]

    func groups(in text: NSString, runEnd: Int, token: Bool) -> Zip2Sequence<[LoomGlyphGroup], [NSRange]> {
        let groups = token && !indices.isEmpty ? [LoomGlyphGroup(location: -1, glyphs: indices.indices)]
            : Array(LoomGlyphGroups(indices, in: text))
        return zip(groups, LoomGlyphGroup.ranges(of: groups, runEnd: runEnd, in: text))
    }

    func extent(of glyphs: Range<Int>) -> LoomLineExtent {
        LoomLineExtent(of: glyphs, positions: positions, advances: advances)
    }
}
