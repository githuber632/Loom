import XCTest
@testable import LoomUI

final class HalfPrecisionTests: XCTestCase {
    private func assertMatchesFloat16(_ x: Float, file: StaticString = #filePath, line: UInt = #line) {
        guard #available(macOS 11.0, *) else { return }
        let expected = Float(Float16(x))
        let actual = LoomMetalGlassPipelines.halfPrecision(x)
        XCTAssertEqual(actual.bitPattern, expected.bitPattern, "\(x)", file: file, line: line)
    }

    func testEveryOpacityStepMatchesFloat16() {
        for step in 0 ... 255 {
            assertMatchesFloat16(Float(step) / 255)
        }
    }

    func testRoundingEdgesMatchFloat16() {
        let values: [Float] = [
            1, -1, 0.5, 2049, 2051, 1 + 1.0 / 2048, 1 + 3.0 / 2048, 65504, 65519.99, 65520, -65520, 1e6,
            6.1035156e-05, 6.0e-05, 5.9604645e-08, 2.9802322e-08, 2.9802326e-08, 1e-9, .ulpOfOne,
        ]
        for value in values {
            assertMatchesFloat16(value)
        }
    }

    func testSampledFloatsMatchFloat16() {
        var state: UInt32 = 0x9E37_79B9
        for _ in 0 ..< 200_000 {
            state = state &* 1_664_525 &+ 1_013_904_223
            let value = Float(bitPattern: state)
            guard value.isFinite else { continue }
            assertMatchesFloat16(value)
        }
    }

    func testSpecialValuesPassThrough() {
        XCTAssertEqual(LoomMetalGlassPipelines.halfPrecision(0).bitPattern, Float(0).bitPattern)
        XCTAssertEqual(LoomMetalGlassPipelines.halfPrecision(-0.0).bitPattern, Float(-0.0).bitPattern)
        XCTAssertEqual(LoomMetalGlassPipelines.halfPrecision(.infinity), .infinity)
        XCTAssertTrue(LoomMetalGlassPipelines.halfPrecision(.nan).isNaN)
    }

    func testLayerOpacityKeepsItsQuantization() {
        XCTAssertEqual(LoomMetalGlassPipelines.layerOpacity(0), 0)
        XCTAssertEqual(LoomMetalGlassPipelines.layerOpacity(1), 1)
        guard #available(macOS 11.0, *) else { return }
        XCTAssertEqual(LoomMetalGlassPipelines.layerOpacity(0.5), Double(Float(Float16(Float(128.0 / 255)))))
        XCTAssertEqual(LoomMetalGlassPipelines.layerOpacity(0.3), Double(Float(Float16(Float(77.0 / 255)))))
    }
}
