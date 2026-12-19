import SwiftUI

@main
struct ChaoGardenApp: App {
    private var isArtPreview: Bool {
        ProcessInfo.processInfo.arguments.contains("-artpreview")
    }

    var body: some Scene {
        WindowGroup {
            content
                .preferredColorScheme(.light)
        }
    }

    @ViewBuilder
    private var content: some View {
        #if DEBUG
        if isArtPreview {
            ArtPreviewView()
        } else {
            RootView()
        }
        #else
        RootView()
        #endif
    }
}
