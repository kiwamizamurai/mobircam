// 通信の手順は cb360-pc-thermal (GPL-3.0) をもとにしている。
import Foundation

final class MobirCamera {
    enum Command: String {
        case startVideo = "StartX=1"
        case stopVideo = "StopX=1"
        case closeShutter = "ShutterOff=1"
        case openShutter = "ShutterOn=1"
        case runCorrection = "DoNUC=1"
    }

    private let transport: USBTransport
    private var assembler = FrameAssembler()

    init() throws {
        transport = try USBTransport()
    }

    func send(_ command: Command) throws {
        try transport.write(Data(command.rawValue.utf8))
    }

    func setDetectIndex(_ index: Int) throws {
        try transport.write(Data("SetDetectIndex=".utf8) + Self.littleEndian(index))
    }

    func readParameter(page: Int, length: Int) throws -> [UInt8] {
        var result: [UInt8] = []
        var address = page * 0x800
        let end = address + length
        while address < end {
            let wanted = min(end - address, 51200)
            var command = Data("GetArmParam=".utf8)
            for value in [address / 0x800, address % 0x800, wanted] {
                command += Self.littleEndian(value)
            }
            try transport.write(command)
            let target = result.count + wanted
            var timeouts = 0
            while result.count < target {
                let size = USBTransport.requestSize(remaining: target - result.count)
                if let chunk = transport.read(timeout: 0.5, size: size), !chunk.isEmpty {
                    result += chunk
                } else {
                    timeouts += 1
                    guard timeouts < 3 else {
                        throw CameraError.calibrationReadFailed(received: result.count, expected: length)
                    }
                }
            }
            address += wanted
        }
        return Array(result.prefix(length))
    }

    func halt() {
        try? send(.openShutter)
        Thread.sleep(forTimeInterval: 0.2)
        try? send(.stopVideo)
        Thread.sleep(forTimeInterval: 0.3)
    }

    func discardPendingVideo() {
        for _ in 0..<64 where transport.read(timeout: 0.1) == nil { break }
        assembler.reset()
    }

    func nextFrame() throws -> Frame {
        var failures = 0
        while true {
            if let frame = assembler.next() { return frame }
            if let chunk = transport.read(timeout: 0.5), !chunk.isEmpty {
                assembler.append(chunk)
                failures = 0
            } else {
                failures += 1
                if failures >= 6 { throw CameraError.noVideo }
            }
        }
    }

    private static func littleEndian(_ value: Int) -> Data {
        Data([UInt8(value & 0xFF), UInt8(value >> 8 & 0xFF)])
    }
}
