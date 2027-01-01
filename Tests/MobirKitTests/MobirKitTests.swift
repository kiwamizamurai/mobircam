import XCTest
@testable import MobirKit

private func packet(closed: Bool = false, pixel: UInt16 = 1000) -> [UInt8] {
    var bytes = [UInt8](repeating: 0, count: Sensor.frameSize)
    bytes.replaceSubrange(0..<4, with: Sensor.magics[1])
    bytes[HeaderOffset.shutterClosed.rawValue] = closed ? 1 : 0
    for i in 0..<Sensor.width * Sensor.rows {
        let value: UInt16 = i < Sensor.width * Sensor.referenceRows ? 0 : pixel
        bytes[Sensor.headerSize + i * 2] = UInt8(value & 0xFF)
        bytes[Sensor.headerSize + i * 2 + 1] = UInt8(value >> 8)
    }
    return bytes
}

final class FrameTests: XCTestCase {
    func testAssemblesFrameSplitAcrossReads() {
        var assembler = FrameAssembler()
        let bytes = [UInt8](repeating: 0, count: 7) + packet(pixel: 4321)
        for start in stride(from: 0, to: bytes.count - 100, by: 5000) {
            assembler.append(Array(bytes[start..<min(start + 5000, bytes.count - 100)]))
            XCTAssertNil(assembler.next())
        }
        assembler.append(Array(bytes.suffix(100)))
        let frame = assembler.next()
        XCTAssertEqual(frame?.pixels.count, Sensor.pixelCount)
        XCTAssertEqual(frame?.pixels.first, 4321)
        XCTAssertNil(assembler.next())
    }

    func testReadsShutterFlag() {
        XCTAssertTrue(Frame(packet(closed: true)).isShutterClosed)
        XCTAssertFalse(Frame(packet()).isShutterClosed)
    }

    func testReadRequestNeverExceedsWhatIsLeft() {
        XCTAssertEqual(USBTransport.requestSize(remaining: 1), 512)
        XCTAssertEqual(USBTransport.requestSize(remaining: 2048), 2048)
        XCTAssertEqual(USBTransport.requestSize(remaining: 51200), USBTransport.maximumRead)
    }
}

final class ThermalTests: XCTestCase {
    func testCorrectionSubtractsReferenceAndAppliesGain() {
        let calibration = Calibration(module: 2, ranges: [0, 10000],
                                      gain: Array(repeating: [UInt16](repeating: 16384, count: Sensor.pixelCount), count: 2),
                                      curves: Array(repeating: (0..<600).map { UInt16($0) }, count: 2))
        let reference = Reference(pixels: [Float](repeating: 900, count: Sensor.pixelCount), mean: 900, sensor: 0, lens: 0)
        XCTAssertEqual(correct(Frame(packet(pixel: 1000)), reference, calibration, 0).first, 1100)
    }

    func testOrientationAndExtremes() {
        var values = [Float](repeating: 20, count: Sensor.pixelCount)
        values[10 * Sensor.width + 5] = 40
        values[0] = 99
        let thermogram = Thermogram(values)
        XCTAssertEqual(thermogram.hottest, 10 * Sensor.width + 5)
        XCTAssertEqual(thermogram.oriented(mirrored: true, flipped: false)[Sensor.width - 6, 10], 40)
        XCTAssertEqual(thermogram.oriented(mirrored: false, flipped: true)[5, Sensor.height - 11], 40)
    }
}
