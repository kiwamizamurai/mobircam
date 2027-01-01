/// 1 枚分の温度。画面の向きに合わせた並べ替えと、集計をする。
public struct Thermogram: Equatable, Sendable {
    public let values: [Float]

    public init(_ values: [Float]) {
        precondition(values.count == Sensor.pixelCount)
        self.values = values
    }

    public func oriented(mirrored: Bool, flipped: Bool) -> Thermogram {
        var result = values
        for y in 0..<Sensor.height {
            for x in 0..<Sensor.width {
                let sx = mirrored ? Sensor.width - 1 - x : x
                let sy = flipped ? Sensor.height - 1 - y : y
                result[y * Sensor.width + x] = values[sy * Sensor.width + sx]
            }
        }
        return Thermogram(result)
    }

    public subscript(x: Int, y: Int) -> Float { values[y * Sensor.width + x] }

    public var center: Float { self[Sensor.width / 2, Sensor.height / 2] }

    /// 端の 3 画素は不安定なので、最高と最低の対象にしない。
    private var inner: [Int] {
        values.indices.filter { i in
            (3..<Sensor.width - 3).contains(i % Sensor.width) && (3..<Sensor.height - 3).contains(i / Sensor.width)
        }
    }

    public var hottest: Int { inner.max { values[$0] < values[$1] }! }
    public var coldest: Int { inner.min { values[$0] < values[$1] }! }

    /// 色の割り当てに使う、下から 1% と 99% の温度。
    public var displayRange: ClosedRange<Float> {
        let sorted = values.sorted()
        return sorted[sorted.count / 100]...sorted[sorted.count * 99 / 100]
    }
}
