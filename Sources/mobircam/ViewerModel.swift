import AppKit
import Combine
import MobirKit
import UniformTypeIdentifiers

/// 画面の状態。カメラの出来事を受け取り、画像にする。
@MainActor
final class ViewerModel: ObservableObject {
    enum Status: Equatable {
        case connecting, calibrating, running
        case failed(CameraError?, String)
    }

    @Published private(set) var image: CGImage?
    @Published private(set) var thermogram: Thermogram?
    @Published private(set) var status = Status.connecting
    @Published var frozen = false

    let settings: Settings
    private var latest: Thermogram?
    private var worker: CameraWorker?
    private var changes: AnyCancellable?

    init(settings: Settings) {
        self.settings = settings
        changes = settings.objectWillChange.receive(on: DispatchQueue.main).sink { [weak self] in
            self?.redraw()
        }
    }

    func start() {
        let worker = CameraWorker { [weak self] event in
            Task { @MainActor [weak self] in self?.receive(event) }
        }
        self.worker = worker
        worker.start()
    }

    func stop() {
        worker?.stop()
    }

    func calibrate() {
        worker?.calibrate()
    }

    private func receive(_ event: CameraWorker.Event) {
        switch event {
        case .connecting: status = .connecting
        case .calibrating: status = .calibrating
        case .running: status = .running
        case .failed(let error, let detail): status = .failed(error, detail)
        case .temperatures(let values):
            guard !frozen else { return }
            latest = Thermogram(values)
            redraw()
        }
    }

    private func redraw() {
        guard let latest else { return }
        let oriented = latest.oriented(mirrored: settings.mirrored, flipped: settings.flipped)
        thermogram = oriented
        image = render(oriented, palette: settings.palette)
    }

    func copy() {
        guard let image else { return }
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setData(encode(image, as: .png), forType: .png)
    }

    func save() {
        guard let image else { return }
        let data = encode(image, as: .png)
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.png]
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyyMMdd-HHmmss"
        panel.nameFieldStringValue = "thermal-\(formatter.string(from: Date())).png"
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            try data.write(to: url)
        } catch {
            let alert = NSAlert()
            alert.messageText = settings.text(.saveFailed)
            alert.informativeText = error.localizedDescription
            alert.runModal()
        }
    }
}
