import SwiftUI

struct ToolbarView: View {
    @ObservedObject var model: ViewerModel
    @ObservedObject var settings: Settings
    @Binding var showsSettings: Bool

    var body: some View {
        HStack(spacing: 4) {
            tool(model.frozen ? "play.fill" : "pause.fill", model.frozen ? .resume : .freeze) { model.frozen.toggle() }
            tool("arrow.triangle.2.circlepath", .calibrate, model.calibrate)
            tool("doc.on.doc", .copy, model.copy)
            tool("square.and.arrow.down", .save, model.save)
            divider
            ForEach(Palette.allCases) { item in swatch(item) }
            divider
            tool("slider.horizontal.3", .settings) { showsSettings.toggle() }
                .popover(isPresented: $showsSettings, arrowEdge: .top) { SettingsView(settings: settings) }
        }
        .padding(.horizontal, 14).padding(.vertical, 9)
        .background(.ultraThinMaterial, in: Capsule())
        .overlay(Capsule().strokeBorder(.white.opacity(0.1)))
        .shadow(color: .black.opacity(0.5), radius: 14, y: 6)
    }

    private var divider: some View {
        Divider().frame(height: 22).padding(.horizontal, 6)
    }

    private func tool(_ symbol: String, _ title: Message, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 3) {
                Image(systemName: symbol).font(.system(size: 16, weight: .medium)).frame(height: 20)
                Text(settings.text(title)).font(.system(size: 10)).lineLimit(1).fixedSize()
            }
            .frame(minWidth: 62)
            .padding(.horizontal, 2)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func swatch(_ item: Palette) -> some View {
        Button { settings.palette = item } label: {
            Circle()
                .fill(LinearGradient(gradient: item.gradient, startPoint: .bottomLeading, endPoint: .topTrailing))
                .frame(width: 20, height: 20)
                .padding(3)
                .overlay(Circle().strokeBorder(.white, lineWidth: settings.palette == item ? 2 : 0))
        }
        .buttonStyle(.plain)
        .help(settings.text(item.title))
        .accessibilityLabel(settings.text(item.title))
    }
}
