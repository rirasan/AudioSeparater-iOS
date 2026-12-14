import SwiftUI

/// Phase 2（ONNX Runtime + htdemucs_6s による端末内分離）のプレースホルダ。
/// 現時点では画面だけ用意し、分離処理は未実装。
struct SeparateView: View {
    @State private var youtubeURL: String = ""

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.background.ignoresSafeArea()
                VStack(spacing: 20) {
                    Image(systemName: "waveform.path.ecg")
                        .font(.system(size: 48))
                        .foregroundColor(Theme.accent)
                    Text("端末内分離は準備中")
                        .font(.headline)
                        .foregroundColor(Theme.textPrimary)
                    Text("Phase 2 で ONNX Runtime + htdemucs_6s を組み込み、\niPhone 上で6ステム分離できるようにする予定です。\nそれまでは PC 版で分離したステムを\nライブラリに取り込んで使ってください。")
                        .font(.subheadline)
                        .foregroundColor(Theme.textSecondary)
                        .multilineTextAlignment(.center)

                    VStack(spacing: 12) {
                        TextField("YouTube URL（Phase 2）", text: $youtubeURL)
                            .textFieldStyle(.roundedBorder)
                            .disabled(true)
                        Button("分離する（Phase 2）") {}
                            .buttonStyle(.borderedProminent)
                            .tint(Theme.accent)
                            .disabled(true)
                        Button("音声ファイルを選ぶ（Phase 2）") {}
                            .buttonStyle(.bordered)
                            .disabled(true)
                    }
                    .padding(.horizontal)
                    .opacity(0.5)
                }
                .padding()
            }
            .navigationTitle("分離")
        }
    }
}
