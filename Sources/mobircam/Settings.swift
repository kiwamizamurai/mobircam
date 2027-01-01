import SwiftUI

/// 利用者の設定。読み書きはここだけで行う。
@MainActor
final class Settings: ObservableObject {
    private let store: UserDefaults

    @Published var language: Language { didSet { store.set(language.rawValue, forKey: "language") } }
    @Published var palette: Palette { didSet { store.set(palette.rawValue, forKey: "palette") } }
    @Published var fahrenheit: Bool { didSet { store.set(fahrenheit, forKey: "fahrenheit") } }
    @Published var markers: Bool { didSet { store.set(markers, forKey: "markers") } }
    @Published var mirrored: Bool { didSet { store.set(mirrored, forKey: "mirrored") } }
    @Published var flipped: Bool { didSet { store.set(flipped, forKey: "flipped") } }

    init(store: UserDefaults = .standard) {
        self.store = store
        language = store.string(forKey: "language").flatMap(Language.init) ?? .system
        palette = store.string(forKey: "palette").flatMap(Palette.init) ?? .iron
        fahrenheit = store.bool(forKey: "fahrenheit")
        markers = store.object(forKey: "markers") as? Bool ?? true
        mirrored = store.bool(forKey: "mirrored")
        flipped = store.bool(forKey: "flipped")
    }

    func text(_ message: Message) -> String {
        message.text(language)
    }

    func temperature(_ celsius: Float) -> String {
        fahrenheit ? String(format: "%.1f℉", celsius * 9 / 5 + 32) : String(format: "%.1f℃", celsius)
    }
}
