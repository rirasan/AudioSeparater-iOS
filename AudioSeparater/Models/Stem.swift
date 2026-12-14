import SwiftUI

/// htdemucs_6s の6ステム定義。色はデスクトップ版 ui/style.py に合わせている。
enum StemKind: String, CaseIterable, Identifiable {
    case vocals
    case bass
    case drums
    case piano
    case guitar
    case other

    var id: String { rawValue }

    /// ステムファイル名（拡張子なし）。Demucs の出力名と一致させる。
    var fileName: String { rawValue }

    var displayName: String {
        switch self {
        case .vocals: return "ボーカル"
        case .bass: return "ベース"
        case .drums: return "ドラム"
        case .piano: return "ピアノ"
        case .guitar: return "ギター"
        case .other: return "その他"
        }
    }

    var color: Color {
        switch self {
        case .vocals: return Color(red: 0xE5 / 255.0, green: 0x73 / 255.0, blue: 0x73 / 255.0)
        case .bass: return Color(red: 0xFF / 255.0, green: 0xB7 / 255.0, blue: 0x4D / 255.0)
        case .drums: return Color(red: 0x64 / 255.0, green: 0xB5 / 255.0, blue: 0xF6 / 255.0)
        case .piano: return Color(red: 0x81 / 255.0, green: 0xC7 / 255.0, blue: 0x84 / 255.0)
        case .guitar: return Color(red: 0xBA / 255.0, green: 0x68 / 255.0, blue: 0xC8 / 255.0)
        case .other: return Color(red: 0x90 / 255.0, green: 0xA4 / 255.0, blue: 0xAE / 255.0)
        }
    }
}

/// ライブラリ内の1曲。Documents/Songs/<曲名>/ 配下のステムファイル群を表す。
struct Song: Identifiable, Hashable {
    let folderURL: URL
    /// 存在するステムだけ入る（6本そろっていなくても再生できる）
    let stemURLs: [StemKind: URL]

    var id: String { folderURL.path }
    var name: String { folderURL.lastPathComponent }
    var stemCount: Int { stemURLs.count }
}
