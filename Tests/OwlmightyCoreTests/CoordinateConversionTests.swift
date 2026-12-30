import CoreGraphics
import Testing

@testable import OwlmightyCore

@Suite struct CoordinateConversionTests {
    @Test(arguments: [
        // プライマリディスプレイ上
        (CGRect(x: 100, y: 100, width: 200, height: 50), CGRect(x: 100, y: 750, width: 200, height: 50)),
        // プライマリの左にある副ディスプレイ（xが負）
        (CGRect(x: -500, y: 0, width: 100, height: 100), CGRect(x: -500, y: 800, width: 100, height: 100)),
        // プライマリの上にある副ディスプレイ（AppKitではyがプライマリ高さ以上、CGでは負）
        (CGRect(x: 0, y: 900, width: 1920, height: 1080), CGRect(x: 0, y: -1080, width: 1920, height: 1080)),
    ])
    func appKitRectIsConvertedToTopLeftOriginUsingPrimaryHeight(appKit: CGRect, expected: CGRect) {
        let converted = CoordinateSpace.topLeftRect(fromBottomLeft: appKit, primaryHeight: 900)

        #expect(converted == expected)
    }

    @Test(arguments: [
        // scale 1
        (CGRect(x: 10, y: 20, width: 100, height: 50), CGRect(x: 0, y: 0, width: 1440, height: 900), 1.0,
         CGRect(x: 10, y: 20, width: 100, height: 50)),
        // Retina（scale 2）
        (CGRect(x: 10, y: 20, width: 100, height: 50), CGRect(x: 0, y: 0, width: 1440, height: 900), 2.0,
         CGRect(x: 20, y: 40, width: 200, height: 100)),
        // 原点がずれた副ディスプレイ（左にあり、xが負）
        (CGRect(x: -1900, y: 100, width: 300, height: 200), CGRect(x: -1920, y: 0, width: 1920, height: 1080), 2.0,
         CGRect(x: 40, y: 200, width: 600, height: 400)),
    ])
    func pointRectIsConvertedToPixelRectOfItsDisplay(
        pointRect: CGRect, display: CGRect, scale: CGFloat, expected: CGRect
    ) {
        let pixels = CoordinateSpace.pixelRect(forPointRect: pointRect, inDisplay: display, scale: scale)

        #expect(pixels == expected)
    }

    @Test func partOutsideTheDisplayIsClipped() {
        let display = CGRect(x: 0, y: 0, width: 1440, height: 900)
        let pointRect = CGRect(x: 1400, y: 850, width: 100, height: 100)

        let pixels = CoordinateSpace.pixelRect(forPointRect: pointRect, inDisplay: display, scale: 2)

        #expect(pixels == CGRect(x: 2800, y: 1700, width: 80, height: 100))
    }

    @Test func fractionalPixelRectIsRoundedOutwardToWholePixels() {
        let display = CGRect(x: 0, y: 0, width: 1440, height: 900)
        let pointRect = CGRect(x: 10.25, y: 20.75, width: 100.25, height: 50.25)

        let pixels = CoordinateSpace.pixelRect(forPointRect: pointRect, inDisplay: display, scale: 2)

        // 左上 (20.5, 41.5)→(20, 41)、右下 (221.0, 142.0) はちょうど整数なのでそのまま
        #expect(pixels == CGRect(x: 20, y: 41, width: 201, height: 101))
    }

    @Test func overlaySelectionIsConvertedToTheCropRectOfTheCapturedImage() {
        // オーバーレイのビュー（左下原点）上で (100, 100) から 200x50 を選択。ディスプレイは 1440x900、scale 2
        let selection = CGRect(x: 100, y: 100, width: 200, height: 50)

        let crop = CoordinateSpace.cropRect(
            forOverlaySelection: selection, displaySize: CGSize(width: 1440, height: 900), scale: 2)

        // 上端からの距離は 900 - 150 = 750pt → 1500px
        #expect(crop == CGRect(x: 200, y: 1500, width: 400, height: 100))
    }

    @Test func rectCompletelyOutsideTheDisplayIsEmpty() {
        let display = CGRect(x: 0, y: 0, width: 1440, height: 900)
        let pointRect = CGRect(x: 2000, y: 0, width: 100, height: 100)

        let pixels = CoordinateSpace.pixelRect(forPointRect: pointRect, inDisplay: display, scale: 2)

        #expect(pixels.isEmpty)
    }
}
