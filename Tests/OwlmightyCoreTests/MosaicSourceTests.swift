import CoreGraphics
import Testing

@testable import OwlmightyCore

@Suite struct MosaicSourceTests {
    @Test func fineDetailIsAveragedIntoUniformBlocks() {
        let source = MosaicSource(image: TestImages.checkerboard(width: 160, height: 160))

        let blocks = PixelBuffer(source.blocks(ofSize: 16)!)

        for y in 0..<blocks.height {
            for x in 0..<blocks.width {
                // 1画素を抜き取っただけなら差は0.5になる。縮小フィルタは四隅で0.12ほどずれる
                #expect(abs(blocks[x, y].red - 0.5) < 0.2, "(\(x), \(y))")
            }
        }
    }

    @Test(arguments: [
        (160, 160, 10, 10),
        (161, 175, 11, 11),
        (5, 200, 1, 13),
        (5, 5, 1, 1),
    ])
    func partialBlocksAtTheEdgesCountAsWholeBlocks(width: Int, height: Int, columns: Int, rows: Int) {
        let source = MosaicSource(image: TestImages.solid(width: width, height: height))

        let blocks = source.blocks(ofSize: 16)

        #expect(blocks?.width == columns)
        #expect(blocks?.height == rows)
    }

    @Test func blocksOfTheSameSizeAreComputedOnlyOnce() {
        let source = MosaicSource(image: TestImages.checkerboard(width: 64, height: 64))

        let first = source.blocks(ofSize: 16)
        let other = source.blocks(ofSize: 32)

        #expect(source.blocks(ofSize: 16) === first)
        #expect(source.blocks(ofSize: 32) === other)
        #expect(first?.width == 4)
        #expect(other?.width == 2)
    }

    @Test(arguments: [
        (CGFloat(2), 16),
        (CGFloat(4), 24),
        (CGFloat(8), 48),
        (CGFloat(0), 16),
    ])
    func thickerStylesGetCoarserBlocksButNeverFinerThanTheMinimum(lineWidth: CGFloat, expected: Int) {
        let style = Style(color: .red, lineWidth: lineWidth, fontSize: 28)

        #expect(style.mosaicBlockSize == expected)
    }
}
