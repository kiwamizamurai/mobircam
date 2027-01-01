import Foundation
import MobirKit

/// `mobircam snap <file.png>` で 1 枚保存する。
@MainActor
func snapshot(to path: String) throws {
    let settings = Settings()
    let thermogram = Thermogram(try Session().measure())
    let image = render(thermogram, palette: settings.palette)
    try encode(image, as: .png).write(to: URL(fileURLWithPath: path))
    let readings: [(Message, Float)] = [
        (.center, thermogram.center),
        (.minimum, thermogram.values[thermogram.coldest]),
        (.maximum, thermogram.values[thermogram.hottest]),
    ]
    print("\(settings.text(.saved)): \(path)")
    print(readings.map { "\(settings.text($0.0)) \(settings.temperature($0.1))" }.joined(separator: " / "))
}

let arguments = Array(CommandLine.arguments.dropFirst())
if arguments.first == "snap", arguments.count == 2 {
    do {
        try snapshot(to: arguments[1])
    } catch let error as CameraError {
        FileHandle.standardError.write(Data("\(Settings().text(Message(error)))\n".utf8))
        exit(1)
    } catch {
        FileHandle.standardError.write(Data("\(error.localizedDescription)\n".utf8))
        exit(1)
    }
} else if arguments.first == "snap" {
    print(Settings().text(.usage))
    exit(2)
} else {
    MobircamApp.main()
}
