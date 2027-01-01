import MobirKit
import SwiftUI

struct ContentView: View {
    @ObservedObject var model: ViewerModel
    @ObservedObject var settings: Settings
    @State private var showsSettings = false
    @State private var hovering = false

    var body: some View {
        ImageView(model: model, settings: settings)
            .ignoresSafeArea()
            .overlay(alignment: .top) {
                chrome(ReadingsView(thermogram: model.thermogram, settings: settings)
                    .padding(.top, 10).padding(.bottom, 24), from: .top)
            }
            .overlay(alignment: .bottom) {
                chrome(ToolbarView(model: model, settings: settings, showsSettings: $showsSettings)
                    .padding(.bottom, 12), from: .bottom)
            }
            .overlay(alignment: .trailing) {
                if let thermogram = model.thermogram, showsChrome {
                    ScaleView(range: thermogram.displayRange, settings: settings).padding(.trailing, 8)
                }
            }
            .frame(minWidth: 640, minHeight: 480)
            .onHover { hovering = $0 }
            .preferredColorScheme(.dark)
    }

    private var showsChrome: Bool { hovering || showsSettings || model.image == nil || model.frozen }

    private func chrome(_ content: some View, from edge: UnitPoint) -> some View {
        content
            .frame(maxWidth: .infinity)
            .background(LinearGradient(colors: [.black.opacity(0.55), .clear], startPoint: edge,
                                       endPoint: edge == .top ? .bottom : .top))
            .opacity(showsChrome ? 1 : 0)
            .animation(.easeInOut(duration: 0.2), value: showsChrome)
    }
}
