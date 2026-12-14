import SwiftUI

struct ContentView: View {
    var body: some View {
        TabView {
            LibraryView()
                .tabItem {
                    Label("ライブラリ", systemImage: "music.note.list")
                }
            SeparateView()
                .tabItem {
                    Label("分離", systemImage: "waveform.path.ecg")
                }
        }
        .tint(Theme.accent)
    }
}
