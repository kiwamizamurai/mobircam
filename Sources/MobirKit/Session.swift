import Foundation

/// 接続から温度の取得まで。呼び出しは 1 つのスレッドから行う。
public final class Session {
    private let camera: MobirCamera
    private let calibration: Calibration
    private var index = 0
    private var reference = Reference(pixels: [], mean: 0, sensor: 0, lens: 0)
    public private(set) var calibratedAt = Date()

    /// 最初の 1 枚が届かないことがあるので、つなぎ直して再試行する。
    public init(attempts: Int = 5) throws {
        var attempt = 1
        while true {
            let camera = try MobirCamera()
            camera.halt()
            camera.discardPendingVideo()
            do {
                let calibration = try Calibration(reading: camera)
                try camera.send(.startVideo)
                let first = try camera.nextFrame()
                self.camera = camera
                self.calibration = calibration
                index = calibration.index(for: first.sensorTemperature(module: calibration.module))
                break
            } catch {
                camera.halt()
                guard attempt < attempts else { throw error }
                attempt += 1
                Thread.sleep(forTimeInterval: 1.0)
            }
        }
        try camera.setDetectIndex(index)
        try calibrate()
    }

    deinit {
        camera.halt()
    }

    /// シャッターを閉じて補正を実行し、その後の画像を基準にする。
    public func calibrate() throws {
        try camera.send(.closeShutter)
        defer { try? camera.send(.openShutter) }
        var waited = 0
        while !(try camera.nextFrame().isShutterClosed) {
            waited += 1
            guard waited < 100 else { throw CameraError.shutterDidNotClose }
        }
        try camera.send(.runCorrection)
        var recent: [Frame] = []
        let until = Date().addingTimeInterval(2.0)
        while Date() < until {
            let frame = try camera.nextFrame()
            if frame.isShutterClosed {
                recent.append(frame)
                if recent.count > 8 { recent.removeFirst() }
            }
        }
        guard let last = recent.last else { throw CameraError.noReferenceFrame }
        var pixels = [Float](repeating: 0, count: Sensor.pixelCount)
        for frame in recent {
            for (i, value) in frame.pixels.enumerated() { pixels[i] += Float(value) / Float(recent.count) }
        }
        reference = Reference(pixels: pixels, mean: pixels.reduce(0, +) / Float(pixels.count),
                              sensor: last.sensorTemperature(module: calibration.module),
                              lens: last.lensTemperature)
        try camera.send(.openShutter)
        for _ in 0..<12 { _ = try camera.nextFrame() }
        calibratedAt = Date()
    }

    /// 次の 1 枚の、画素ごとの表面温度(推定、℃)。
    public func measure() throws -> [Float] {
        var frame = try camera.nextFrame()
        while frame.isShutterClosed { frame = try camera.nextFrame() }
        let corrected = correct(frame, reference, calibration, index)
        return temperatures(corrected, frame, reference, calibration, index)
    }
}
