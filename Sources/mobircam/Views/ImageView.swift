import MobirKit
import SwiftUI

/// 映像と、その上の目印。
struct ImageView: View {
    @ObservedObject var model: ViewerModel
    @ObservedObject var settings: Settings
    @State private var pointer: CGPoint?

    var body: some View {
        ZStack {
            Color.black
            if let image = model.image {
                Image(decorative: image, scale: 1)
                    .resizable()
                    .overlay(GeometryReader { geometry in overlay(geometry.size) })
                    .aspectRatio(CGFloat(Sensor.width) / CGFloat(Sensor.height), contentMode: .fit)
            }
            if let message {
                HStack(spacing: 8) {
                    if model.image == nil { ProgressView().controlSize(.small) }
                    Text(message)
                }
                .padding(.horizontal, 14).padding(.vertical, 8)
                .background(.ultraThinMaterial, in: Capsule())
            }
        }
    }

    private var message: String? {
        switch model.status {
        case .connecting: return settings.text(.connecting)
        case .calibrating: return settings.text(.calibrating)
        case .failed(let error, let detail): return error.map { settings.text(Message($0)) } ?? detail
        case .running: return nil
        }
    }

    private func overlay(_ size: CGSize) -> some View {
        let cell = CGSize(width: size.width / CGFloat(Sensor.width), height: size.height / CGFloat(Sensor.height))
        return ZStack(alignment: .topLeading) {
            Color.clear.contentShape(Rectangle())
            Image(systemName: "plus").foregroundStyle(.white).position(x: size.width / 2, y: size.height / 2)
            if let thermogram = model.thermogram {
                if settings.markers {
                    marker(thermogram, thermogram.hottest, .red, cell)
                    marker(thermogram, thermogram.coldest, .cyan, cell)
                }
                if let pointer {
                    let x = min(max(Int(pointer.x / cell.width), 0), Sensor.width - 1)
                    let y = min(max(Int(pointer.y / cell.height), 0), Sensor.height - 1)
                    label(settings.temperature(thermogram[x, y]))
                        .position(x: min(pointer.x + 36, size.width - 30), y: max(pointer.y - 16, 12))
                }
            }
        }
        .onContinuousHover { phase in
            if case .active(let point) = phase { pointer = point } else { pointer = nil }
        }
    }

    private func marker(_ thermogram: Thermogram, _ index: Int, _ color: Color, _ cell: CGSize) -> some View {
        let point = CGPoint(x: (CGFloat(index % Sensor.width) + 0.5) * cell.width,
                            y: (CGFloat(index / Sensor.width) + 0.5) * cell.height)
        return ZStack {
            Circle().stroke(color, lineWidth: 2).frame(width: 14, height: 14).position(point)
            label(settings.temperature(thermogram.values[index]))
                .position(x: point.x, y: point.y > 30 ? point.y - 18 : point.y + 18)
        }
    }

    private func label(_ text: String) -> some View {
        Text(text)
            .font(.caption.monospacedDigit())
            .padding(3)
            .background(.black.opacity(0.7), in: RoundedRectangle(cornerRadius: 4))
            .foregroundStyle(.white)
    }
}
