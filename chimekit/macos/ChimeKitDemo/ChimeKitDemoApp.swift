import SwiftUI

@main
struct ChimeKitDemoApp: App {
    init() {
        // Force dark mode (SpaceX aesthetic)
        NSApp.appearance = NSAppearance(named: .darkAqua)
    }
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .frame(minWidth: 900, minHeight: 600)
                .preferredColorScheme(.dark)
        }
        .windowStyle(.titleBar)
        .defaultSize(width: 1000, height: 700)
    }
}
