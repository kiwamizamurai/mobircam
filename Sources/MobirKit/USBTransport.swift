import Foundation
import IOKit
import IOUSBHost

final class USBTransport {
    private static let vendor = 0x0525
    private static let products = [0xA4A0, 0xA4A1]
    private static let packetSize = 512
    static let maximumRead = 16384

    private let interface: IOUSBHostInterface
    private let input: IOUSBHostPipe
    private let output: IOUSBHostPipe

    init() throws {
        let deviceService = Self.service("IOUSBHostDevice", [:])
        guard deviceService != 0 else { throw CameraError.notFound }
        let device = try IOUSBHostDevice(__ioService: deviceService, options: [], queue: nil, interestHandler: nil)
        IOObjectRelease(deviceService)
        try device.__configure(withValue: 1, matchInterfaces: true)

        var interfaceService: io_service_t = 0
        for _ in 0..<40 where interfaceService == 0 {
            interfaceService = Self.service("IOUSBHostInterface", ["bInterfaceNumber": 1])
            if interfaceService == 0 { Thread.sleep(forTimeInterval: 0.05) }
        }
        guard interfaceService != 0 else { throw CameraError.noInterface }
        interface = try IOUSBHostInterface(__ioService: interfaceService, options: [], queue: nil, interestHandler: nil)
        IOObjectRelease(interfaceService)
        try interface.selectAlternateSetting(1)
        input = try interface.copyPipe(withAddress: 0x81)
        output = try interface.copyPipe(withAddress: 0x01)
    }

    func write(_ bytes: Data) throws {
        var sent = 0
        try output.__sendIORequest(with: NSMutableData(data: bytes), bytesTransferred: &sent, completionTimeout: 1.0)
    }

    func read(timeout: TimeInterval, size: Int = maximumRead) -> [UInt8]? {
        let buffer = NSMutableData(length: size)!
        var count = 0
        do {
            try input.__sendIORequest(with: buffer, bytesTransferred: &count, completionTimeout: timeout)
        } catch {
            recoverAfterTimeout()
            if count == 0 { return nil }
        }
        return Array(UnsafeBufferPointer(start: buffer.bytes.assumingMemoryBound(to: UInt8.self), count: count))
    }

    static func requestSize(remaining: Int) -> Int {
        min(maximumRead, (remaining + packetSize - 1) / packetSize * packetSize)
    }

    private func recoverAfterTimeout() {
        try? input.clearStall()
    }

    private static func service(_ className: String, _ properties: [String: Int]) -> io_service_t {
        for product in products {
            let matching = IOServiceMatching(className) as NSMutableDictionary
            var wanted = properties
            wanted["idVendor"] = vendor
            wanted["idProduct"] = product
            matching["IOPropertyMatch"] = wanted
            let found = IOServiceGetMatchingService(kIOMainPortDefault, matching)
            if found != 0 { return found }
        }
        return 0
    }
}
