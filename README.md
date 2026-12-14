# AudioSeparater iOS（ネイティブ版・Phase 1）

SwiftUI 製の iPhone / iPad 向け AudioSeparater。Mac がなくても、
GitHub Actions の macOS ランナーで未署名 IPA をビルドし、SideStore で
実機にインストールする運用を前提にしている。

## 現在できること（Phase 1）

- ダークテーマ（デスクトップ版の配色に準拠）
- 曲ライブラリ一覧（アプリ内 `Documents/Songs/<曲名>/` のフォルダを列挙）
- 6ステムミキサー（ボーカル / ベース / ドラム / ピアノ / ギター / その他）
  - 音量スライダー（0〜150%）、ミュート、ソロ
  - AVAudioEngine で全ステム同期再生、再生 / 一時停止、シークバー、最初から
  - バックグラウンド再生対応
- ステムの取り込み（アプリ内ファイルピッカー、またはファイルApp経由）
- 分離タブは Phase 2 のプレースホルダ

対応 iOS: 16 以降。外部依存ライブラリなし。

## 構成

Xcode プロジェクトファイルはコミットせず、[XcodeGen](https://github.com/yonaskolb/XcodeGen)
の `project.yml` から CI 上で生成する。

```
ios_app/                       ← このフォルダの中身がリポジトリのルート
├── project.yml                XcodeGen 定義
├── .github/workflows/
│   └── build-ipa.yml          未署名 IPA ビルド
└── AudioSeparater/
    ├── App/                   エントリポイント
    ├── Models/                StemKind / Song
    ├── Services/              LibraryStore / MixerEngine (AVAudioEngine)
    ├── Views/                 ライブラリ / ミキサー / 分離(プレースホルダ)
    └── Resources/
        ├── Info.plist         手書き
        └── Assets.xcassets/   アプリアイコン（デスクトップ版と同一）
```

## 手順1: GitHub リポジトリを作って push する

1. GitHub で新規リポジトリを作る（例: `AudioSeparater-iOS`）。
   - **公開リポジトリ推奨**: 非公開だと macOS ランナーの実行時間が
     無料枠を10倍速で消費する（月2,000分 → 実質200分）。公開なら無料枠の制限なし。
     コードに秘密情報は含まれていない（トークン等は一切なし）。
2. この `ios_app` フォルダの**中身**をリポジトリのルートに置いて push する。
   `.github/workflows/build-ipa.yml` がリポジトリ直下の `.github` に来ることが重要。
   PC（Windows）からは GitHub Desktop か、コマンドラインで:

   ```powershell
   cd C:\path\to\ios_app
   git init
   git add .
   git commit -m "AudioSeparater iOS Phase 1"
   git branch -M main
   git remote add origin https://github.com/<ユーザー名>/AudioSeparater-iOS.git
   git push -u origin main
   ```

## 手順2: GitHub Actions で IPA を作る

- `main` に push すると自動でビルドが走る。手動で回す場合は
  リポジトリの **Actions** タブ →「Build unsigned IPA」→ **Run workflow**。
- 完了したら、その実行ページの下部 **Artifacts** から
  `AudioSeparater-unsigned-ipa` をダウンロードする（zip の中に
  `AudioSeparater-unsigned.ipa` が入っている）。
- アーティファクトの保存期間は既定で90日。消えたら再実行すればよい。

## 手順3: SideStore で iPhone に入れる

1. SideStore 本体の導入は公式ドキュメントの手順に従う
   （初回だけ PC とのペアリング作業が必要。Apple ID は無料アカウントで可）。
2. ダウンロードした IPA を iPhone に送り（AirDrop / ファイルApp / iCloud Drive など）、
   SideStore の「My Apps」→「+」から IPA を選んでインストールする。
3. 初回起動時に「信頼されていないデベロッパ」と出たら、
   設定 → 一般 → VPNとデバイス管理 から自分の Apple ID を信頼する。

### 7日更新の注意（無料 Apple ID の制限）

- 無料 Apple ID で署名したアプリは **7日で期限切れ**になり、起動できなくなる。
  SideStore が同じ Wi-Fi 内で自動更新（Refresh）してくれる設定にしておくこと。
  SideStore 本体も同じ制限を受けるので、両方まとめて更新される。
- 無料アカウントで同時に入れられる自作アプリは **3つまで**（SideStore 本体を含む）。
- 期限が切れてもアプリ内データ（取り込んだステム）は消えない。
  Refresh すればそのまま使える。ただしアプリを削除するとデータも消える。

## 使い方: 曲の入れ方

PC 版で分離済みのステムフォルダ（`vocals.wav` など6ファイル）を入れる。

- **アプリから**: ライブラリ右上の「+」→ ステムファイルをまとめて選択。
  `Imported-日時` という曲名で取り込まれる（曲名変更はファイルAppでフォルダ名を変更）。
- **ファイルAppから**: 「このiPhone内 → AudioSeparater → Songs」の中に
  曲名フォルダを作り、ステムファイルを入れる。アプリに戻って再読み込み。

ファイル名は `vocals / bass / drums / piano / guitar / other`（拡張子は
wav / mp3 / m4a / flac / aiff）。6本そろっていなくても、ある分だけで再生できる。
WAV は容量が大きいので、iPhone 用には MP3 / M4A 化したステムがおすすめ。

## Phase 2 計画: 端末内分離

- ONNX Runtime（CoreML Execution Provider）+ htdemucs_6s の ONNX 変換モデルを
  組み込み、iPhone 上で6ステム分離する。
- モデルは300MB超になる見込みなので、アプリ同梱ではなく初回ダウンロード方式にする。
  （Demucs の学習済み重みは科学目的提供のため、配布形態は要検討。自分用サイドロードの
  範囲では問題になりにくいが、公開配布はしない前提。）
- 入力は音声ファイル選択から。YouTube URL からのダウンロードは規約面の懸念があるため
  後回し、または PC / Web 版経由の連携にする。
- 分離中は進捗表示とキャンセル、バックグラウンド実行の扱いを設計する。
  1曲あたり数分かかる想定で、発熱・電池消費の注意書きも入れる。

## トラブルシューティング

- **Actions が失敗する**: 実行ログの「Build (unsigned)」ステップを見る。
  Swift のコンパイルエラーなら該当行が表示される。
- **IPA がインストールできない**: SideStore の Refresh が切れていないか、
  無料枠の3アプリ制限に当たっていないかを確認。
- **曲が表示されない**: フォルダが `Songs` 直下にあるか、ファイル名が
  ステム名と一致しているかを確認し、ライブラリ左上の再読み込みを押す。
- **Bundle ID**: `com.rirasan.AudioSeparater`（`project.yml` で変更可）。
  SideStore がインストール時に再署名するので、衝突しない限りそのままでよい。
