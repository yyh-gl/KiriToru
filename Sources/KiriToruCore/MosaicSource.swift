import CoreGraphics

/// The pixelated versions of one image that mosaic annotations reveal in place of the original pixels.
public final class MosaicSource {
    private let image: CGImage
    private var blocksBySize: [Int: CGImage] = [:]

    public init(image: CGImage) {
        self.image = image
    }

    var bounds: CGRect { CGRect(x: 0, y: 0, width: image.width, height: image.height) }

    /// The image reduced to one pixel per block, or nil if it could not be created.
    func blocks(ofSize blockSize: Int) -> CGImage? {
        if let cached = blocksBySize[blockSize] { return cached }
        let blocks = ImageScaling.downscaled(
            image, toWidth: blockCount(covering: image.width, blockSize: blockSize),
            height: blockCount(covering: image.height, blockSize: blockSize))
        blocksBySize[blockSize] = blocks
        return blocks
    }

    private func blockCount(covering length: Int, blockSize: Int) -> Int {
        (length + blockSize - 1) / blockSize
    }
}
