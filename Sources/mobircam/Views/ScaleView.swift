import SwiftUI

extension Palette {
    var gradient: Gradient {
        let colors = self.colors
        return Gradient(colors: stride(from: 0, through: 255, by: 15).map { i in
            Color(red: Double(colors[i].0) / 255, green: Double(colors[i].1) / 255, blue: Double(colors[i].2) / 255)
        })
    }
}

struct ScaleView: View {
    let range: ClosedRange<Float>
    @ObservedObject var settings: Settings

    var body: some View {
        VStack(spacing: 8) {
            Text(settings.temperature(range.upperBound))
            Capsule()
                .fill(LinearGradient(gradient: settings.palette.gradient, startPoint: .bottom, endPoint: .top))
                .frame(width: 10)
            Text(settings.temperature(range.lowerBound))
        }
        .font(.caption.monospacedDigit())
        .foregroundStyle(.white)
        .shadow(color: .black, radius: 3)
        .frame(width: 52, height: 260)
    }
}
