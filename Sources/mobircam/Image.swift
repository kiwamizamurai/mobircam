import CoreGraphics
import Foundation
import MobirKit
import ImageIO
import UniformTypeIdentifiers

enum Palette: String, CaseIterable, Identifiable {
    case iron, white, black, rainbow

    var id: String { rawValue }

    var title: Message {
        switch self {
        case .iron: return .iron
        case .white: return .whiteHot
        case .black: return .blackHot
        case .rainbow: return .rainbow
        }
    }

    private var stops: [(Double, Double, Double)] {
        switch self {
        case .iron: return [(0, 0, 0), (48, 8, 110), (140, 20, 130), (215, 55, 60), (245, 130, 10), (252, 220, 60), (255, 255, 240)]
        case .white: return [(0, 0, 0), (255, 255, 255)]
        case .black: return [(255, 255, 255), (0, 0, 0)]
        case .rainbow: return [(0, 0, 130), (0, 90, 255), (0, 200, 200), (60, 200, 60), (250, 230, 30), (255, 120, 0), (220, 0, 0)]
        }
    }

    var colors: [(UInt8, UInt8, UInt8)] {
        let stops = self.stops
        return (0..<256).map { i in
            let position = Double(i) / 255 * Double(stops.count - 1)
            let low = min(Int(position), stops.count - 2)
            let t = position - Double(low)
            func mix(_ a: Double, _ b: Double) -> UInt8 { UInt8(a + (b - a) * t) }
            return (mix(stops[low].0, stops[low + 1].0), mix(stops[low].1, stops[low + 1].1), mix(stops[low].2, stops[low + 1].2))
        }
    }
}

func render(_ thermogram: Thermogram, palette: Palette, scale: Int = 6) -> CGImage {
    let colors = palette.colors
    let values = thermogram.values
    let range = thermogram.displayRange
    let low = range.lowerBound
    let span = max(range.upperBound - low, 2)
    var rgba = [UInt8](repeating: 255, count: Sensor.width * Sensor.height * 4)
    for (i, value) in values.enumerated() {
        let color = colors[Int(max(0, min(1, (value - low) / span)) * 255)]
        rgba[i * 4] = color.0
        rgba[i * 4 + 1] = color.1
        rgba[i * 4 + 2] = color.2
    }
    let space = CGColorSpaceCreateDeviceRGB()
    let info = CGImageAlphaInfo.noneSkipLast.rawValue
    let small = rgba.withUnsafeMutableBytes { bytes in
        CGContext(data: bytes.baseAddress, width: Sensor.width, height: Sensor.height, bitsPerComponent: 8,
                  bytesPerRow: Sensor.width * 4, space: space, bitmapInfo: info)!.makeImage()!
    }
    let large = CGContext(data: nil, width: Sensor.width * scale, height: Sensor.height * scale,
                          bitsPerComponent: 8, bytesPerRow: 0, space: space, bitmapInfo: info)!
    large.interpolationQuality = .high
    large.draw(small, in: CGRect(x: 0, y: 0, width: Sensor.width * scale, height: Sensor.height * scale))
    return large.makeImage()!
}

func encode(_ image: CGImage, as type: UTType) -> Data {
    let data = NSMutableData()
    let destination = CGImageDestinationCreateWithData(data, type.identifier as CFString, 1, nil)!
    CGImageDestinationAddImage(destination, image, nil)
    CGImageDestinationFinalize(destination)
    return data as Data
}
