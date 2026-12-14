import SwiftUI

/// デスクトップ版 ui/style.py のダークテーマに合わせた配色。
enum Theme {
    static let background = Color.black
    static let card = Color(red: 0x0D / 255.0, green: 0x11 / 255.0, blue: 0x17 / 255.0)
    static let elevated = Color(red: 0x16 / 255.0, green: 0x1B / 255.0, blue: 0x22 / 255.0)
    static let border = Color(red: 0x30 / 255.0, green: 0x36 / 255.0, blue: 0x3D / 255.0)
    static let accent = Color(red: 0x3B / 255.0, green: 0x82 / 255.0, blue: 0xF6 / 255.0)
    static let textPrimary = Color(red: 0xE6 / 255.0, green: 0xED / 255.0, blue: 0xF3 / 255.0)
    static let textSecondary = Color(red: 0x8B / 255.0, green: 0x94 / 255.0, blue: 0x9E / 255.0)
}

func formatTime(_ seconds: TimeInterval) -> String {
    guard seconds.isFinite, seconds >= 0 else { return "0:00" }
    let total = Int(seconds.rounded())
    return String(format: "%d:%02d", total / 60, total % 60)
}
