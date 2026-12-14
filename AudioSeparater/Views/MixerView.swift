import SwiftUI

struct MixerView: View {
    let song: Song
    @StateObject private var engine = MixerEngine()
    @State private var isScrubbing = false
    @State private var scrubValue: Double = 0

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()
            ScrollView {
                VStack(spacing: 16) {
                    transport
                    ForEach(StemKind.allCases) { kind in
                        stemRow(kind)
                    }
                }
                .padding()
            }
        }
        .navigationTitle(song.name)
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { engine.load(song: song) }
        .onDisappear { engine.unload() }
        .alert(
            "エラー",
            isPresented: Binding(
                get: { engine.errorMessage != nil },
                set: { if !$0 { engine.errorMessage = nil } })
        ) {
            Button("OK", role: .cancel) { engine.errorMessage = nil }
        } message: {
            Text(engine.errorMessage ?? "")
        }
    }

    // MARK: - 再生コントロール

    private var transport: some View {
        VStack(spacing: 8) {
            Slider(
                value: Binding(
                    get: { isScrubbing ? scrubValue : engine.currentTime },
                    set: { scrubValue = $0 }),
                in: 0...max(engine.duration, 0.01)
            ) { editing in
                if editing {
                    isScrubbing = true
                    scrubValue = engine.currentTime
                } else {
                    engine.seek(to: scrubValue)
                    isScrubbing = false
                }
            }
            .tint(Theme.accent)

            HStack {
                Text(formatTime(isScrubbing ? scrubValue : engine.currentTime))
                Spacer()
                Text(formatTime(engine.duration))
            }
            .font(.caption.monospacedDigit())
            .foregroundColor(Theme.textSecondary)

            HStack(spacing: 32) {
                Button {
                    engine.seek(to: 0)
                } label: {
                    Image(systemName: "backward.end.fill")
                        .font(.title2)
                }
                .accessibilityLabel("最初から")

                Button {
                    engine.togglePlayPause()
                } label: {
                    Image(systemName: engine.isPlaying ? "pause.circle.fill" : "play.circle.fill")
                        .font(.system(size: 56))
                }
                .accessibilityLabel(engine.isPlaying ? "一時停止" : "再生")
            }
            .foregroundColor(Theme.textPrimary)
        }
        .padding()
        .background(Theme.card)
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Theme.border, lineWidth: 1))
    }

    // MARK: - ステム行

    @ViewBuilder
    private func stemRow(_ kind: StemKind) -> some View {
        let available = song.stemURLs[kind] != nil
        VStack(spacing: 8) {
            HStack(spacing: 8) {
                Circle()
                    .fill(kind.color)
                    .frame(width: 10, height: 10)
                Text(kind.displayName)
                    .font(.headline)
                    .foregroundColor(Theme.textPrimary)
                if !available {
                    Text("なし")
                        .font(.caption)
                        .foregroundColor(Theme.textSecondary)
                }
                Spacer()
                Text("\(Int((state(for: kind).volume * 100).rounded()))%")
                    .font(.caption.monospacedDigit())
                    .foregroundColor(Theme.textSecondary)
                toggleButton(
                    title: "M",
                    isOn: state(for: kind).isMuted,
                    color: Color(red: 0xDC / 255.0, green: 0x26 / 255.0, blue: 0x26 / 255.0)
                ) {
                    updateState(for: kind) { $0.isMuted.toggle() }
                }
                .accessibilityLabel("\(kind.displayName) ミュート")
                toggleButton(
                    title: "S",
                    isOn: state(for: kind).isSolo,
                    color: Color(red: 0xD9 / 255.0, green: 0x77 / 255.0, blue: 0x06 / 255.0)
                ) {
                    updateState(for: kind) { $0.isSolo.toggle() }
                }
                .accessibilityLabel("\(kind.displayName) ソロ")
            }
            Slider(
                value: Binding(
                    get: { Double(state(for: kind).volume) },
                    set: { newValue in
                        updateState(for: kind) { $0.volume = Float(newValue) }
                    }),
                in: 0...1.5
            )
            .tint(kind.color)
        }
        .padding()
        .background(Theme.card)
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Theme.border, lineWidth: 1))
        .opacity(available ? 1.0 : 0.4)
        .disabled(!available)
    }

    private func toggleButton(
        title: String, isOn: Bool, color: Color, action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Text(title)
                .font(.caption.bold())
                .frame(width: 32, height: 28)
                .foregroundColor(isOn ? .white : Theme.textSecondary)
                .background(isOn ? color : Theme.elevated)
                .cornerRadius(6)
                .overlay(
                    RoundedRectangle(cornerRadius: 6)
                        .stroke(Theme.border, lineWidth: 1))
        }
        .buttonStyle(.plain)
    }

    // MARK: - 状態アクセス

    private func state(for kind: StemKind) -> StemState {
        engine.stemStates[kind] ?? StemState()
    }

    private func updateState(for kind: StemKind, _ mutate: (inout StemState) -> Void) {
        var state = state(for: kind)
        mutate(&state)
        engine.stemStates[kind] = state
    }
}
