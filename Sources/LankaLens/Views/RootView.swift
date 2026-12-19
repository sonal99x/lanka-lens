import SwiftUI

/// Top-level tab container. Each tab owns its own NavigationStack.
struct RootView: View {
    var body: some View {
        TabView {
            ScanView()
                .tabItem { Label("Scan", systemImage: "camera.viewfinder") }
            CollectionView()
                .tabItem { Label("Collection", systemImage: "square.grid.2x2.fill") }
            MapScreen()
                .tabItem { Label("Map", systemImage: "map.fill") }
        }
        .tint(.brandGreen)
    }
}

#Preview {
    RootView()
        .modelContainer(for: Finding.self, inMemory: true)
}
