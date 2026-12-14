import SwiftUI
import UniformTypeIdentifiers

struct LibraryView: View {
    @StateObject private var store = LibraryStore()
    @State private var showingImporter = false

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.background.ignoresSafeArea()
                if store.songs.isEmpty {
                    emptyState
                } else {
                    songList
                }
            }
            .navigationTitle("ライブラリ")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        showingImporter = true
                    } label: {
                        Image(systemName: "plus")
                    }
                    .accessibilityLabel("ステムを取り込む")
                }
                ToolbarItem(placement: .navigationBarLeading) {
                    Button {
                        store.scan()
                    } label: {
                        Image(systemName: "arrow.clockwise")
                    }
                    .accessibilityLabel("再読み込み")
                }
            }
            .fileImporter(
                isPresented: $showingImporter,
                allowedContentTypes: [.audio],
                allowsMultipleSelection: true
            ) { result in
                switch result {
                case .success(let urls):
                    store.importStems(from: urls)
                case .failure(let error):
                    store.lastError = "取り込みに失敗しました: \(error.localizedDescription)"
                }
            }
            .alert(
                "エラー",
                isPresented: Binding(
                    get: { store.lastError != nil },
                    set: { if !$0 { store.lastError = nil } })
            ) {
                Button("OK", role: .cancel) { store.lastError = nil }
            } message: {
                Text(store.lastError ?? "")
            }
            .onAppear { store.scan() }
        }
    }

    private var songList: some View {
        List {
            ForEach(store.songs) { song in
                NavigationLink {
                    MixerView(song: song)
                } label: {
                    HStack(spacing: 12) {
                        Image(systemName: "waveform")
                            .foregroundColor(Theme.accent)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(song.name)
                                .foregroundColor(Theme.textPrimary)
                                .lineLimit(1)
                            Text("\(song.stemCount) ステム")
                                .font(.caption)
                                .foregroundColor(Theme.textSecondary)
                        }
                    }
                }
                .listRowBackground(Theme.card)
            }
            .onDelete { offsets in
                for index in offsets {
                    store.delete(store.songs[index])
                }
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .refreshable { store.scan() }
    }

    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "music.note.list")
                .font(.system(size: 48))
                .foregroundColor(Theme.textSecondary)
            Text("曲がまだありません")
                .font(.headline)
                .foregroundColor(Theme.textPrimary)
            Text("右上の＋からステムファイル（vocals.wav など）を\nまとめて取り込むか、ファイルAppで\nAudioSeparater / Songs の中に\n曲フォルダを入れてください。")
                .font(.subheadline)
                .foregroundColor(Theme.textSecondary)
                .multilineTextAlignment(.center)
            Button("ステムを取り込む") {
                showingImporter = true
            }
            .buttonStyle(.borderedProminent)
            .tint(Theme.accent)
        }
        .padding()
    }
}
