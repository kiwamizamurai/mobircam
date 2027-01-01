// 補正と温度の計算は cb360-pc-thermal (GPL-3.0) の processing.py を移したもの。
import Foundation

private func words(_ bytes: [UInt8]) -> [UInt16] {
    stride(from: 0, to: bytes.count - 1, by: 2).map { UInt16(bytes[$0]) | UInt16(bytes[$0 + 1]) << 8 }
}

struct Calibration {
    static let curvePoints = 600
    let module: Int
    let ranges: [UInt16]
    let gain: [[UInt16]]
    let curves: [[UInt16]]

    init(module: Int, ranges: [UInt16], gain: [[UInt16]], curves: [[UInt16]]) {
        self.module = module
        self.ranges = ranges
        self.gain = gain
        self.curves = curves
    }

    init(reading camera: MobirCamera) throws {
        module = Int(try camera.readParameter(page: 490, length: 1)[0])
        let count = Int(words(try camera.readParameter(page: 488, length: 2))[0])
        guard (2...32).contains(count) else { throw CameraError.invalidCalibration(tables: count) }
        ranges = words(try camera.readParameter(page: 487, length: count * 2))
        let all = words(try camera.readParameter(page: 300, length: count * Sensor.width * Sensor.rows * 2))
        let size = Sensor.width * Sensor.rows
        let skip = Sensor.width * Sensor.referenceRows
        gain = (0..<count).map { Array(all[($0 * size + skip)..<(($0 + 1) * size)]) }
        let curve = words(try camera.readParameter(page: 462, length: count * Self.curvePoints * 2))
        curves = (0..<count).map { Array(curve[($0 * Self.curvePoints)..<(($0 + 1) * Self.curvePoints)]) }
    }

    func index(for sensorTemperature: Double) -> Int {
        let target = Int(sensorTemperature * 100)
        return min(ranges.firstIndex { Int($0) >= target } ?? ranges.count - 1, ranges.count - 1)
    }
}

struct Reference {
    let pixels: [Float]
    let mean: Float
    let sensor: Double
    let lens: Double
}

func correct(_ frame: Frame, _ reference: Reference, _ calibration: Calibration, _ index: Int) -> [Float] {
    let gain = calibration.gain[index]
    return (0..<frame.pixels.count).map { i in
        let value = reference.mean + (Float(frame.pixels[i]) - reference.pixels[i]) * Float(gain[i]) / 8192
        return min(max(value.rounded(.down), 0), 65535)
    }
}

func temperatures(_ corrected: [Float], _ frame: Frame, _ reference: Reference,
                  _ calibration: Calibration, _ index: Int) -> [Float] {
    let sensor = frame.sensorTemperature(module: calibration.module)
    let lensDelta = frame.lensTemperature - reference.lens
    let sensorDelta = sensor - frame.signed(.referenceTemperature) / 100
    let k0 = frame.signed(.k0), k1 = frame.signed(.k1), k2 = frame.signed(.k2)
    let k3 = frame.signed(.k3), k4 = frame.signed(.k4), k5 = frame.signed(.k5)
    let fine = frame.signed(.fineOffset) / 100, kf = frame.signed(.kf)
    let drift = pow(lensDelta, 3) * k3 / 100 + pow(lensDelta, 2) * k4 / 100 + lensDelta * k5
        + (sensor - reference.sensor) * k2
    let offset = Double(Int(100 * lensDelta))
    let values = corrected.map { Double($0 - reference.mean) - offset }

    func apply(_ curveIndex: Int) -> [Double] {
        let curve = calibration.curves[curveIndex]
        let position = min(max(Int(frame.shutterTemperature * 10 + 200), 0), curve.count - 1)
        let base = Double(curve[position])
        return values.map { value in
            let raw = sensorDelta * value
            let scaled = Int16(truncatingIfNeeded: Int(max(min((raw * k1) / 3 * 100, 1e18), -1e18)))
            let adjust = Double((Int32(scaled) >> 25) - Int32(scaled.signum()))
            let compensated = value + raw * k0 * sensorDelta * 1e4 + adjust + (drift / 100_000).rounded(.down)
            let bounded = min(max(compensated, -32768), 32767)
            let target = min(max((bounded * kf / 10_000).rounded(.down) + base, -32768), 32767)
            let cached = min(max(target, Double(curve[0])), Double(curve[curve.count - 1]))
            var low = 0, high = curve.count
            while low < high {
                let middle = (low + high) / 2
                if Double(curve[middle]) < cached { low = middle + 1 } else { high = middle }
            }
            return Double(low) / 10 - 20 + fine
        }
    }

    let table = calibration.ranges.map(Double.init)
    let upper = max(index, 1)
    let current = apply(upper - 1), neighbor = apply(upper)
    let scaledSensor = sensor * 100
    let t1: Double, t2: Double
    if index == 0 {
        (t1, t2) = (scaledSensor - table[0], table[1] - scaledSensor)
    } else if index == table.count - 1 {
        (t1, t2) = (table[index - 1] - scaledSensor, scaledSensor - table[index])
    } else {
        (t1, t2) = (table[index] - scaledSensor, scaledSensor - table[index - 1])
    }
    let total = t1 + t2
    if abs(total) < 1e-9 { return current.map { Float($0) } }
    return zip(current, neighbor).map { Float($0 * (1 - t1 / total) + $1 * (1 - t2 / total)) }
}
