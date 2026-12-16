import AVFoundation
import Combine
import Foundation

final class SoundPlayer: NSObject, ObservableObject, AVAudioPlayerDelegate {
    @Published private(set) var currentSound: SoundItem?
    @Published private(set) var isPlaying = false
    @Published var isAutoRepeat: Bool = UserDefaults.standard.bool(forKey: SoundPlayer.autoRepeatKey) {
        didSet {
            guard oldValue != isAutoRepeat else { return }
            UserDefaults.standard.set(isAutoRepeat, forKey: Self.autoRepeatKey)
        }
    }
    @Published private(set) var progress: Double = 0
    @Published private(set) var elapsed: TimeInterval = 0
    @Published private(set) var totalDuration: TimeInterval = 0

    private static let autoRepeatKey = "burmalda.autoRepeat"

    private var player: AVAudioPlayer?
    private var currentURL: URL?
    private var progressTimer: Timer?

    /// ??????? ???? ???????? (??????????? ?????????? ???????????).
    var isLooping: Bool { isAutoRepeat }

    override init() {
        super.init()
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleInterruption(_:)),
            name: AVAudioSession.interruptionNotification,
            object: nil
        )
    }

    deinit {
        progressTimer?.invalidate()
        NotificationCenter.default.removeObserver(self)
    }

    // MARK: - Управление воспроизведением

    func play(_ sound: SoundItem, url: URL) {
        player?.stop()
        invalidateTimer()

        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .default, options: [.duckOthers])
            try session.setActive(true)

            let newPlayer = try AVAudioPlayer(contentsOf: url)
            newPlayer.delegate = self
            newPlayer.numberOfLoops = isLooping ? -1 : 0
            newPlayer.prepareToPlay()

            player = newPlayer
            currentURL = url
            currentSound = sound
            totalDuration = newPlayer.duration > 0 ? newPlayer.duration : max(sound.duration, 0)
            elapsed = 0
            progress = 0

            let started = newPlayer.play()
            isPlaying = started
            if started {
                startTimer()
            } else {
                deactivateSession()
            }
        } catch {
            player = nil
            currentURL = nil
            isPlaying = false
            currentSound = nil
            totalDuration = 0
            elapsed = 0
            progress = 0
            deactivateSession()
        }
    }

    func togglePause() {
        guard let player else { return }

        if isPlaying {
            player.pause()
            isPlaying = false
            invalidateTimer()
            deactivateSession()
            return
        }

        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .default, options: [.duckOthers])
            try session.setActive(true)

            player.numberOfLoops = isLooping ? -1 : 0

            if player.currentTime >= player.duration - 0.03 {
                player.currentTime = 0
                elapsed = 0
                progress = 0
            }

            let started = player.play()
            isPlaying = started
            if started {
                startTimer()
            }
        } catch {
            isPlaying = false
        }
    }

    func replay() {
        guard let player else { return }

        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .default, options: [.duckOthers])
            try session.setActive(true)

            player.stop()
            player.currentTime = 0
            player.numberOfLoops = isLooping ? -1 : 0
            player.prepareToPlay()
            elapsed = 0
            progress = 0

            let started = player.play()
            isPlaying = started
            if started {
                startTimer()
            }
        } catch {
            isPlaying = false
        }
    }

    /// Включает или выключает автоповтор текущего звука.
    func toggleLoop() {
        isAutoRepeat.toggle()
        player?.numberOfLoops = isAutoRepeat ? -1 : 0
    }

    func dismiss() {
        player?.stop()
        player = nil
        currentURL = nil
        invalidateTimer()
        deactivateSession()
        currentSound = nil
        isPlaying = false
        progress = 0
        elapsed = 0
        totalDuration = 0
    }

    // MARK: - Таймер и завершение

    private func startTimer() {
        invalidateTimer()

        let timer = Timer(timeInterval: 0.04, repeats: true) { [weak self] _ in
            guard let self, let player = self.player else { return }
            let duration = player.duration > 0 ? player.duration : self.totalDuration
            self.elapsed = player.currentTime
            if duration > 0 {
                self.progress = min(max(player.currentTime / duration, 0), 1)
            }
        }
        RunLoop.main.add(timer, forMode: .common)
        progressTimer = timer
    }

    private func invalidateTimer() {
        progressTimer?.invalidate()
        progressTimer = nil
    }

    private func finishPlayback() {
        invalidateTimer()
        isPlaying = false
        elapsed = totalDuration
        progress = 1
        deactivateSession()
    }

    private func deactivateSession() {
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }

    // MARK: - AVAudioPlayerDelegate

    func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        DispatchQueue.main.async { [weak self] in
            guard let self, self.player === player else { return }

            if self.isLooping, flag, let sound = self.currentSound, let url = self.currentURL {
                // numberOfLoops уже равен -1, но перезапуск с нуля страхует от
                // рассинхрона прогресса на границе трека и освежает мини-плеер.
                self.play(sound, url: url)
            } else {
                self.finishPlayback()
            }
        }
    }

    func audioPlayerDecodeErrorDidOccur(_ player: AVAudioPlayer, error: Error?) {
        DispatchQueue.main.async { [weak self] in
            guard let self, self.player === player else { return }
            self.invalidateTimer()
            self.isPlaying = false
            self.deactivateSession()
        }
    }

    // MARK: - Прерывания

    @objc private func handleInterruption(_ notification: Notification) {
        guard let info = notification.userInfo,
              let rawType = info[AVAudioSessionInterruptionTypeKey] as? UInt,
              let type = AVAudioSession.InterruptionType(rawValue: rawType) else {
            return
        }

        guard type == .began else { return }

        DispatchQueue.main.async { [weak self] in
            guard let self, self.isPlaying else { return }
            self.player?.pause()
            self.isPlaying = false
            self.invalidateTimer()
        }
    }
}
