import Foundation
import os

/// 専用のスレッドでカメラを動かし続ける。USB の読み取りは待ちが長いので、Swift の共有スレッドは使わない。
public final class CameraWorker: Sendable {
    public enum Event: Sendable {
        case connecting
        case calibrating
        case running
        case temperatures([Float])
        case failed(CameraError?, String)
    }

    private struct Control {
        var running = true
        var calibrationWanted = false
    }

    private let control = OSAllocatedUnfairLock(initialState: Control())
    private let finished = DispatchSemaphore(value: 0)
    private let calibrationInterval: TimeInterval
    private let handler: @Sendable (Event) -> Void

    public init(calibrationInterval: TimeInterval = 30, handler: @escaping @Sendable (Event) -> Void) {
        self.calibrationInterval = calibrationInterval
        self.handler = handler
    }

    public func start() {
        Thread { [self] in run() }.start()
    }

    public func calibrate() {
        control.withLock { $0.calibrationWanted = true }
    }

    /// 映像を止めてシャッターを開けるまで待つ。
    public func stop() {
        control.withLock { $0.running = false }
        _ = finished.wait(timeout: .now() + 5)
    }

    private var isRunning: Bool { control.withLock { $0.running } }

    private func run() {
        defer { finished.signal() }
        while isRunning {
            do {
                handler(.connecting)
                try stream(Session())
            } catch {
                handler(.failed(error as? CameraError, error.localizedDescription))
                for _ in 0..<20 where isRunning { Thread.sleep(forTimeInterval: 0.1) }
            }
        }
    }

    private func stream(_ session: Session) throws {
        handler(.running)
        while isRunning {
            try autoreleasepool {
                let wanted = control.withLock { state -> Bool in
                    defer { state.calibrationWanted = false }
                    return state.calibrationWanted
                }
                if wanted || Date().timeIntervalSince(session.calibratedAt) > calibrationInterval {
                    handler(.calibrating)
                    try session.calibrate()
                    handler(.running)
                }
                handler(.temperatures(try session.measure()))
            }
        }
    }
}
