import AVFoundation
import Observation

/// 管理音樂與音效。所有聲音都由 `SynthCore` 即時合成。
@Observable
final class SoundManager {
    enum Effect {
        case countdown, go, eat(combo: Int, big: Bool), hurt, evolve, newBiome, powerUp, powerUpSpawn
        case timeUp, gameOver, merge(level: Int), buy, newSpecies, button, rebirth, achievement, denied, reward
    }

    private(set) var isRunning = false

    @ObservationIgnored private let engine = AVAudioEngine()
    @ObservationIgnored private let core: SynthCore
    @ObservationIgnored private var sfxEnabled = true
    @ObservationIgnored private var lastLayers = -1
    @ObservationIgnored private var lastFast = false

    init() {
        let sampleRate = 44_100.0
        core = SynthCore(sampleRate: sampleRate)
        core.setSong(Song.steps, stepDuration: Song.stepDuration)
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.ambient, mode: .default, options: [.mixWithOthers])
        try? session.setActive(true)
        guard let format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1) else { return }
        let node = SynthCore.makeSourceNode(core: core, format: format)
        engine.attach(node)
        engine.connect(node, to: engine.mainMixerNode, format: format)
        start()
        core.setMusicPlaying(true)
        setNestMusic()
    }

    func start() {
        guard !engine.isRunning else { isRunning = true; return }
        do {
            try engine.start()
            isRunning = true
        } catch {
            isRunning = false
            print("Audio engine failed: \(error)")
        }
    }

    func apply(musicVolume: Double, sfxEnabled: Bool) {
        self.sfxEnabled = sfxEnabled
        core.setVolumes(music: musicVolume, sfx: sfxEnabled ? 1 : 0)
    }

    // MARK: Music

    /// 蟲巢：只有貝斯和旋律，慢一點、小聲一點。
    func setNestMusic() {
        lastLayers = -1
        core.setMusicParameters(gain: 0.45, tempo: 0.85, layers: 2)
    }

    /// 狩獵：型態越高聲部越多；最後 10 秒加速。
    func setHuntMusic(form: Int, timeLeft: Double) {
        let layers = min(4, 2 + form / 3)
        let fast = timeLeft < 10
        guard layers != lastLayers || fast != lastFast else { return }
        lastLayers = layers
        lastFast = fast
        core.setMusicParameters(gain: 0.8, tempo: fast ? 1.22 : 1.0, layers: layers)
    }

    // MARK: Effects

    func play(_ effect: Effect) {
        guard sfxEnabled else { return }
        core.play(tones(for: effect))
    }

    private func tones(for effect: Effect) -> [ToneSpec] {
        typealias T = ToneSpec
        switch effect {
        case .countdown:
            return [T(frequency: 660, duration: 0.12, volume: 0.35, waveform: .triangle)]
        case .go:
            return [T(frequency: 880, duration: 0.3, volume: 0.35, waveform: .pulse, decay: 5),
                    T(frequency: 1320, duration: 0.3, delay: 0.08, volume: 0.25, waveform: .pulse, decay: 5)]
        case .eat(let combo, let big):
            // 連吞越多，音越高
            let f = 420 * pow(1.06, Double(min(combo, 30)))
            var tones = [T(frequency: f, endFrequency: f * 1.6, duration: 0.07, volume: 0.32, waveform: .square, decay: 20),
                         T(frequency: 0, duration: 0.05, volume: 0.15, waveform: .noise, decay: 60)]
            if big {
                tones.append(T(frequency: 160, endFrequency: 60, duration: 0.18, volume: 0.5, waveform: .sine, decay: 10))
            }
            return tones
        case .hurt:
            return [T(frequency: 200, endFrequency: 90, duration: 0.3, volume: 0.35, waveform: .square, decay: 6),
                    T(frequency: 0, duration: 0.2, volume: 0.25, waveform: .noise, decay: 16)]
        case .evolve:
            let notes = [69, 72, 76, 81, 84, 88, 93]
            return notes.enumerated().map { i, n in
                T(frequency: T.midi(n), duration: 0.35, delay: Double(i) * 0.05, volume: 0.22, waveform: .pulse, decay: 5)
            } + [T(frequency: 200, endFrequency: 1800, duration: 0.5, volume: 0.12, waveform: .noise, attack: 0.2, decay: 3)]
        case .newBiome:
            return [76, 81, 88].enumerated().map { i, n in
                T(frequency: T.midi(n), duration: 0.6, delay: Double(i) * 0.12, volume: 0.25, waveform: .bell, decay: 3)
            }
        case .powerUp:
            return [84, 88, 91, 96].enumerated().map { i, n in
                T(frequency: T.midi(n), duration: 0.18, delay: Double(i) * 0.04, volume: 0.22, waveform: .bell, decay: 8)
            }
        case .powerUpSpawn:
            return [T(frequency: T.midi(96), duration: 0.25, volume: 0.12, waveform: .bell, decay: 10)]
        case .timeUp:
            return [72, 76, 79, 84].enumerated().map { i, n in
                T(frequency: T.midi(n), duration: 0.5, delay: Double(i) * 0.1, volume: 0.25, waveform: .pulse, decay: 3)
            }
        case .gameOver:
            return [67, 63, 60, 55].enumerated().map { i, n in
                T(frequency: T.midi(n), duration: 0.3, delay: Double(i) * 0.2, volume: 0.3, waveform: .triangle, decay: 2)
            }
        case .merge(let level):
            let base = 72 + min(level, 15)
            return [T(frequency: 300, endFrequency: 900, duration: 0.09, volume: 0.3, waveform: .sine),
                    T(frequency: T.midi(base), duration: 0.3, delay: 0.06, volume: 0.25, waveform: .bell, decay: 6),
                    T(frequency: T.midi(base + 7), duration: 0.3, delay: 0.12, volume: 0.2, waveform: .bell, decay: 6)]
        case .buy:
            return [T(frequency: 1320, duration: 0.06, volume: 0.25, waveform: .square, decay: 20),
                    T(frequency: 1760, duration: 0.14, delay: 0.06, volume: 0.22, waveform: .square, decay: 12)]
        case .newSpecies:
            return [72, 76, 79, 84, 88, 91, 96].enumerated().map { i, n in
                T(frequency: T.midi(n), duration: 0.6, delay: Double(i) * 0.07, volume: 0.2, waveform: .bell, decay: 3)
            }
        case .button:
            return [T(frequency: 1000, duration: 0.04, volume: 0.15, waveform: .sine)]
        case .rebirth:
            return [57, 64, 69, 72, 76, 81, 84, 88].enumerated().map { i, n in
                T(frequency: T.midi(n), duration: 1.2, delay: Double(i) * 0.12, volume: 0.18, waveform: .bell, decay: 1.5)
            }
        case .achievement:
            return [T(frequency: T.midi(88), duration: 0.3, volume: 0.22, waveform: .bell, decay: 5),
                    T(frequency: T.midi(95), duration: 0.5, delay: 0.1, volume: 0.22, waveform: .bell, decay: 4)]
        case .denied:
            return [T(frequency: 180, duration: 0.12, volume: 0.25, waveform: .square, decay: 10)]
        case .reward:
            return [T(frequency: 1500, endFrequency: 2200, duration: 0.05, volume: 0.12, waveform: .square, decay: 20)]
        }
    }
}
