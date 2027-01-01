import MobirKit
import SwiftUI

struct ReadingsView: View {
    let thermogram: Thermogram?
    @ObservedObject var settings: Settings

    var body: some View {
        HStack(alignment: .lastTextBaseline, spacing: 36) {
            reading(.minimum, thermogram.map { $0.values[$0.coldest] }, .cyan, 22)
            reading(.center, thermogram?.center, .white, 40)
            reading(.maximum, thermogram.map { $0.values[$0.hottest] }, .orange, 22)
        }
        .help(settings.text(.estimated))
    }

    private func reading(_ title: Message, _ value: Float?, _ color: Color, _ size: CGFloat) -> some View {
        VStack(spacing: 2) {
            Text(value.map(settings.temperature) ?? "–")
                .font(.system(size: size, weight: .light, design: .rounded).monospacedDigit())
                .foregroundStyle(color)
            Text(settings.text(title).uppercased())
                .font(.system(size: 10, weight: .semibold)).tracking(1.5).foregroundStyle(.secondary)
        }
        .frame(minWidth: 90)
    }
}
