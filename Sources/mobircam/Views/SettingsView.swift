import SwiftUI

struct SettingsView: View {
    @ObservedObject var settings: Settings

    var body: some View {
        Form {
            Toggle(settings.text(.mirror), isOn: $settings.mirrored)
            Toggle(settings.text(.flip), isOn: $settings.flipped)
            Toggle(settings.text(.markers), isOn: $settings.markers)
            Picker(settings.text(.unit), selection: $settings.fahrenheit) {
                Text("℃").tag(false)
                Text("℉").tag(true)
            }
            .pickerStyle(.segmented)
            Picker(settings.text(.language), selection: $settings.language) {
                ForEach(Language.allCases) { Text($0.name).tag($0) }
            }
        }
        .toggleStyle(.switch)
        .padding(16)
        .frame(width: 280)
    }
}
