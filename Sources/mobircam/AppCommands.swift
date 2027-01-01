import SwiftUI

struct AppCommands: Commands {
    @ObservedObject var model: ViewerModel
    @ObservedObject var settings: Settings

    var body: some Commands {
        CommandGroup(replacing: .newItem) {}
        CommandGroup(replacing: .saveItem) {
            Button(settings.text(.save), action: model.save).keyboardShortcut("s").disabled(model.image == nil)
        }
        CommandGroup(replacing: .pasteboard) {
            Button(settings.text(.copyImage), action: model.copy).keyboardShortcut("c").disabled(model.image == nil)
        }
        CommandMenu(settings.text(.camera)) {
            Button(settings.text(model.frozen ? .resume : .freeze)) { model.frozen.toggle() }
                .keyboardShortcut(.space, modifiers: [])
            Button(settings.text(.calibrate), action: model.calibrate).keyboardShortcut("r")
        }
        CommandGroup(before: .toolbar) {
            Picker(settings.text(.palette), selection: $settings.palette) {
                ForEach(Array(Palette.allCases.enumerated()), id: \.element) { number, item in
                    Text(settings.text(item.title)).tag(item)
                        .keyboardShortcut(KeyEquivalent(Character("\(number + 1)")))
                }
            }
            Toggle(settings.text(.mirror), isOn: $settings.mirrored)
            Toggle(settings.text(.flip), isOn: $settings.flipped)
            Toggle(settings.text(.markers), isOn: $settings.markers)
            Picker(settings.text(.unit), selection: $settings.fahrenheit) {
                Text("℃").tag(false)
                Text("℉").tag(true)
            }
            Picker(settings.text(.language), selection: $settings.language) {
                ForEach(Language.allCases) { Text($0.name).tag($0) }
            }
            Divider()
        }
    }
}
