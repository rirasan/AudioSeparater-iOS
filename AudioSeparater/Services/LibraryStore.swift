import Foundation
import UniformTypeIdentifiers

/// アプリ内 Documents/Songs を走査して曲ライブラリを管理する。
///
/// 想定レイアウト:
///   Documents/Songs/<曲名>/vocals.wav, bass.wav, drums.wav,
///                          piano.wav, guitar.wav, other.wav
/// 拡張子は wav / mp3 / m4a / flac / aiff に対応。ファイルApp経由でも、
/// アプリ内の「ステムを取り込む」からでも追加できる。
final class LibraryStore: ObservableObject {
    @Published private(set) var songs: [Song] = []
    @Published var lastError: String?

    private let audioExtensions: Set<String> = ["wav", "mp3", "m4a", "flac", "aiff", "aif", "caf"]

    var songsDirectory: URL {
        let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return documents.appendingPathComponent("Songs", isDirectory: true)
    }

    init() {
        ensureSongsDirectory()
        scan()
    }

    func ensureSongsDirectory() {
        try? FileManager.default.createDirectory(
            at: songsDirectory, withIntermediateDirectories: true, attributes: nil)
    }

    /// Songs 配下のフォルダを列挙し、ステムファイルがあるものだけ曲として扱う。
    func scan() {
        ensureSongsDirectory()
        let fm = FileManager.default
        guard let entries = try? fm.contentsOfDirectory(
            at: songsDirectory,
            includingPropertiesForKeys: [.isDirectoryKey],
            options: [.skipsHiddenFiles])
        else {
            songs = []
            return
        }

        var found: [Song] = []
        for folder in entries {
            let isDirectory = (try? folder.resourceValues(forKeys: [.isDirectoryKey]))?.isDirectory ?? false
            guard isDirectory else { continue }
            let stemURLs = stemURLs(in: folder)
            if !stemURLs.isEmpty {
                found.append(Song(folderURL: folder, stemURLs: stemURLs))
            }
        }
        songs = found.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }

    private func stemURLs(in folder: URL) -> [StemKind: URL] {
        let fm = FileManager.default
        guard let files = try? fm.contentsOfDirectory(
            at: folder, includingPropertiesForKeys: nil, options: [.skipsHiddenFiles])
        else { return [:] }

        var result: [StemKind: URL] = [:]
        for file in files {
            guard audioExtensions.contains(file.pathExtension.lowercased()) else { continue }
            let baseName = file.deletingPathExtension().lastPathComponent.lowercased()
            if let kind = StemKind(rawValue: baseName), result[kind] == nil {
                result[kind] = file
            }
        }
        return result
    }

    /// ファイルApp等から選んだステムファイル群を、新しい曲フォルダへコピーして取り込む。
    /// 曲名は取り込み日時ベース。あとからファイルAppでフォルダ名を変更できる。
    func importStems(from urls: [URL]) {
        guard !urls.isEmpty else { return }
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyyMMdd-HHmmss"
        let folderName = "Imported-\(formatter.string(from: Date()))"
        let destination = songsDirectory.appendingPathComponent(folderName, isDirectory: true)

        do {
            try FileManager.default.createDirectory(
                at: destination, withIntermediateDirectories: true, attributes: nil)
            var copied = 0
            for url in urls {
                let needsAccess = url.startAccessingSecurityScopedResource()
                defer { if needsAccess { url.stopAccessingSecurityScopedResource() } }
                let target = destination.appendingPathComponent(url.lastPathComponent)
                if FileManager.default.fileExists(atPath: target.path) {
                    try FileManager.default.removeItem(at: target)
                }
                try FileManager.default.copyItem(at: url, to: target)
                copied += 1
            }
            if copied == 0 {
                try? FileManager.default.removeItem(at: destination)
                lastError = "取り込めるファイルがありませんでした"
            }
        } catch {
            lastError = "取り込みに失敗しました: \(error.localizedDescription)"
        }
        scan()
    }

    func delete(_ song: Song) {
        do {
            try FileManager.default.removeItem(at: song.folderURL)
        } catch {
            lastError = "削除に失敗しました: \(error.localizedDescription)"
        }
        scan()
    }
}
