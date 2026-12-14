import AVFoundation
import Darwin
import Foundation

struct StemState: Equatable {
    var volume: Float = 1.0 // 0.0 ... 1.5
    var isMuted: Bool = false
    var isSolo: Bool = false
}

/// AVAudioEngine で全ステムを同期再生するミキサー。
///
/// 各ステムに AVAudioPlayerNode を1つ割り当て、同じ開始時刻で play することで
/// サンプル単位で同期させる。シーク時は全ノードを止めて、指定位置から
/// セグメントを再スケジュールする。
final class MixerEngine: ObservableObject {
    @Published private(set) var isPlaying: Bool = false
    @Published private(set) var currentTime: TimeInterval = 0
    @Published private(set) var duration: TimeInterval = 0
    @Published var stemStates: [StemKind: StemState] = [:] {
        didSet { applyVolumes() }
    }
    @Published var errorMessage: String?

    private let engine = AVAudioEngine()
    private var players: [StemKind: AVAudioPlayerNode] = [:]
    private var files: [StemKind: AVAudioFile] = [:]
    private var timer: Timer?

    /// 再生開始時点の曲内位置と実時刻。現在位置はここから逆算する。
    private var startPosition: TimeInterval = 0
    private var startDate: Date?
    /// スケジュール世代。シーク/停止で増やし、古い完了ハンドラを無効化する。
    private var generation: Int = 0

    deinit {
        timer?.invalidate()
        engine.stop()
    }

    // MARK: - 読み込み

    func load(song: Song) {
        teardown()
        configureAudioSession()

        var maxDuration: TimeInterval = 0
        for kind in StemKind.allCases {
            stemStates[kind] = StemState()
            guard let url = song.stemURLs[kind] else { continue }
            do {
                let file = try AVAudioFile(forReading: url)
                let player = AVAudioPlayerNode()
                engine.attach(player)
                engine.connect(player, to: engine.mainMixerNode, format: file.processingFormat)
                files[kind] = file
                players[kind] = player
                let stemDuration = Double(file.length) / file.processingFormat.sampleRate
                maxDuration = max(maxDuration, stemDuration)
            } catch {
                errorMessage = "\(kind.displayName) の読み込みに失敗しました: \(error.localizedDescription)"
            }
        }
        duration = maxDuration
        currentTime = 0
        startPosition = 0
        applyVolumes()
    }

    func unload() {
        teardown()
        duration = 0
        currentTime = 0
    }

    private func teardown() {
        generation += 1
        stopTimer()
        for player in players.values {
            player.stop()
            engine.detach(player)
        }
        players.removeAll()
        files.removeAll()
        if engine.isRunning {
            engine.stop()
        }
        isPlaying = false
        startDate = nil
    }

    private func configureAudioSession() {
        let session = AVAudioSession.sharedInstance()
        do {
            try session.setCategory(.playback, mode: .default)
            try session.setActive(true)
        } catch {
            errorMessage = "オーディオセッションの設定に失敗しました: \(error.localizedDescription)"
        }
    }

    // MARK: - 再生制御

    func togglePlayPause() {
        if isPlaying {
            pause()
        } else {
            play()
        }
    }

    func play() {
        guard !players.isEmpty, duration > 0 else { return }
        // 曲末まで来ていたら頭から
        if currentTime >= duration - 0.05 {
            currentTime = 0
        }
        scheduleAndPlay(from: currentTime)
    }

    func pause() {
        guard isPlaying else { return }
        currentTime = positionNow()
        generation += 1
        for player in players.values {
            player.stop()
        }
        isPlaying = false
        startDate = nil
        stopTimer()
    }

    func seek(to time: TimeInterval) {
        let clamped = min(max(time, 0), duration)
        currentTime = clamped
        if isPlaying {
            scheduleAndPlay(from: clamped)
        }
    }

    private func scheduleAndPlay(from position: TimeInterval) {
        generation += 1
        let scheduledGeneration = generation

        for player in players.values {
            player.stop()
        }

        do {
            if !engine.isRunning {
                engine.prepare()
                try engine.start()
            }
        } catch {
            errorMessage = "再生エンジンの起動に失敗しました: \(error.localizedDescription)"
            isPlaying = false
            return
        }

        // 全ステムを同じホスト時刻に開始して同期させる
        let startDelay: TimeInterval = 0.1
        let startHostTime = hostTime(after: startDelay)
        let startTime = AVAudioTime(hostTime: startHostTime)

        for (kind, player) in players {
            guard let file = files[kind] else { continue }
            let sampleRate = file.processingFormat.sampleRate
            let startFrame = AVAudioFramePosition(position * sampleRate)
            guard startFrame < file.length else { continue }
            let frameCount = AVAudioFrameCount(file.length - startFrame)
            player.scheduleSegment(
                file,
                startingFrame: startFrame,
                frameCount: frameCount,
                at: nil
            ) { [weak self] in
                DispatchQueue.main.async {
                    self?.handleSegmentFinished(generation: scheduledGeneration)
                }
            }
            player.play(at: startTime)
        }

        startPosition = position
        startDate = Date().addingTimeInterval(startDelay)
        currentTime = position
        isPlaying = true
        applyVolumes()
        startTimer()
    }

    private func handleSegmentFinished(generation finishedGeneration: Int) {
        // シーク・一時停止で無効化された古い完了通知は無視する。
        // 自然終了時は最長ステムの完了でここに来る想定だが、
        // 短いステムの完了でも位置が曲末付近でなければ無視する。
        guard finishedGeneration == generation, isPlaying else { return }
        guard positionNow() >= duration - 0.3 else { return }
        generation += 1
        isPlaying = false
        currentTime = duration
        startDate = nil
        stopTimer()
    }

    // MARK: - 位置追跡

    private func positionNow() -> TimeInterval {
        guard isPlaying, let startDate = startDate else { return currentTime }
        let elapsed = Date().timeIntervalSince(startDate)
        return min(max(startPosition + elapsed, 0), duration)
    }

    private func startTimer() {
        stopTimer()
        let timer = Timer(timeInterval: 0.1, repeats: true) { [weak self] _ in
            guard let self = self, self.isPlaying else { return }
            self.currentTime = self.positionNow()
        }
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    private func stopTimer() {
        timer?.invalidate()
        timer = nil
    }

    // MARK: - 音量

    private func applyVolumes() {
        let anySolo = stemStates.values.contains { $0.isSolo }
        for (kind, player) in players {
            let state = stemStates[kind] ?? StemState()
            let audible = !state.isMuted && (!anySolo || state.isSolo)
            player.volume = audible ? state.volume : 0
        }
    }

    // MARK: - ユーティリティ

    /// mach_absolute_time 基準で「delay 秒後」のホスト時刻を返す。
    private func hostTime(after delay: TimeInterval) -> UInt64 {
        var timebase = mach_timebase_info_data_t()
        mach_timebase_info(&timebase)
        let nanosPerTick = Double(timebase.numer) / Double(timebase.denom)
        let delayTicks = UInt64(delay * 1_000_000_000.0 / nanosPerTick)
        return mach_absolute_time() + delayTicks
    }
}
