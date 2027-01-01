public enum Sensor {
    public static let width = 120
    public static let height = 90
    public static var pixelCount: Int { width * height }
    static let rows = 92
    static let referenceRows = rows - height
    static let headerSize = 240
    static let frameSize = headerSize + width * rows * 2
    static let magics: [[UInt8]] = [[0x55, 0xAA, 0x27, 0x00], [0x55, 0xAA, 0x2A, 0x00]]
}

enum HeaderOffset: Int {
    case shutterRaw = 0x12
    case lensRaw = 0x14
    case sensorRaw = 0x16
    case shutterClosed = 0x18
    case k0 = 0x92, k1 = 0x94, k2 = 0x96, k3 = 0x98, k4 = 0x9A, k5 = 0x9C
    case fineOffset = 0x9E
    case kf = 0xA0
    case referenceTemperature = 0xA2
}

struct Frame {
    let pixels: [UInt16]
    private let header: [UInt8]

    init(_ packet: [UInt8]) {
        header = Array(packet[0..<Sensor.headerSize])
        let base = Sensor.headerSize + Sensor.width * Sensor.referenceRows * 2
        pixels = (0..<Sensor.pixelCount).map { i in
            UInt16(packet[base + i * 2]) | UInt16(packet[base + i * 2 + 1]) << 8
        }
    }

    var isShutterClosed: Bool { unsigned(.shutterClosed) != 0 }
    var shutterTemperature: Double { Self.parameterTemperature(unsigned(.shutterRaw)) }
    var lensTemperature: Double { Self.parameterTemperature(unsigned(.lensRaw)) }

    func unsigned(_ offset: HeaderOffset) -> Int {
        Int(header[offset.rawValue]) | Int(header[offset.rawValue + 1]) << 8
    }

    func signed(_ offset: HeaderOffset) -> Double {
        Double(Int16(truncatingIfNeeded: unsigned(offset)))
    }

    func sensorTemperature(module: Int) -> Double {
        let raw = Double(unsigned(.sensorRaw))
        let value = module == 2 || module == 3 ? (raw * -0.0201 + 371.29) * 100 : (33818e4 - raw * 18181) / 1e3
        return value.rounded(.towardZero) / 100
    }

    private static func parameterTemperature(_ raw: Int) -> Double {
        let x = Double(raw)
        let value = -4.0235e-11 * x * x * x + 1.218402729e-6 * x * x - 0.018218076216914 * x + 127.361304901973
        return (value * 100).rounded(.towardZero) / 100
    }
}

/// USB から届く断片を、映像 1 枚ずつに区切る。
struct FrameAssembler {
    private var pending: [UInt8] = []

    mutating func append(_ bytes: [UInt8]) {
        pending += bytes
    }

    mutating func reset() {
        pending.removeAll()
    }

    mutating func next() -> Frame? {
        guard pending.count >= Sensor.frameSize else { return nil }
        guard let start = (0...(pending.count - 4)).first(where: { i in
            Sensor.magics.contains { pending[i..<i + 4].elementsEqual($0) }
        }) else {
            pending.removeFirst(pending.count - 3)
            return nil
        }
        guard pending.count - start >= Sensor.frameSize else {
            pending.removeFirst(start)
            return nil
        }
        let frame = Frame(Array(pending[start..<start + Sensor.frameSize]))
        pending.removeFirst(start + Sensor.frameSize)
        return frame
    }
}
