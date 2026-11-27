import AVFoundation

nonisolated enum Waveform: Sendable {
    case sine, bell, triangle, square, pulse, noise
}

nonisolated enum AudioBus: Sendable {
    case music, sfx
}

/// 描述一個要合成的音。
nonisolated struct ToneSpec: Sendable {
    var frequency: Double
    var endFrequency: Double?
    var duration: Double
    var delay: Double = 0
    var volume: Double = 0.4
    var waveform: Waveform = .sine
    var attack: Double = 0.004
    /// 指數衰減速率；0 代表線性淡出。
    var decay: Double = 0

    static func midi(_ note: Int) -> Double { 440 * pow(2, Double(note - 69) / 12) }
}

/// 音樂的一個音符：屬於哪一個聲部（layer），聲部數量會隨遊戲進度增加。
nonisolated struct MusicNote: Sendable {
    enum Instrument: Sendable { case kick, snare, hat, bass, lead, arp }
    var midi: Int
    var instrument: Instrument
    var layer: Int
}

/// 在音訊執行緒上即時合成所有聲音的核心，App 裡沒有任何音訊檔。
///
/// - 音樂：一個多聲部 sequencer。`activeLayers` 決定開啟幾個聲部，
///   遊戲用它做出「越進化、音樂越熱鬧」的效果；速度與音量也能即時調整。
/// - 音效：任意 `ToneSpec` 陣列即時混音。
///
/// 會在音訊執行緒與主執行緒之間共享，所有狀態都用 lock 保護。
nonisolated final class SynthCore: @unchecked Sendable {
    private struct Voice {
        var spec: ToneSpec
        var bus: AudioBus
        var time: Double
        var phase: Double = 0
        var noiseState: UInt32
    }

    let sampleRate: Double
    private let lock = NSLock()
    private var voices: [Voice] = []
    private var noiseSeed: UInt32 = 0x1234_5678

    private var steps: [[MusicNote]] = []
    private var stepDuration = 0.125
    private var musicPlaying = false
    private var stepIndex = 0
    private var stepTimer = 0.0
    private var tempo = 1.0
    private var activeLayers = 1
    private var targetMusicGain = 0.0
    private var musicGain = 0.0
    private var musicVolume = 0.7
    private var sfxVolume = 1.0

    init(sampleRate: Double) {
        self.sampleRate = sampleRate
        voices.reserveCapacity(128)
    }

    // MARK: Control (main thread)

    func play(_ tones: [ToneSpec], bus: AudioBus = .sfx) {
        lock.lock(); defer { lock.unlock() }
        for tone in tones { addVoice(tone, bus: bus) }
    }

    func setSong(_ steps: [[MusicNote]], stepDuration: Double) {
        lock.lock(); defer { lock.unlock() }
        self.steps = steps
        self.stepDuration = stepDuration
        stepIndex = 0
        stepTimer = 0
    }

    func setMusicPlaying(_ playing: Bool) {
        lock.lock(); defer { lock.unlock() }
        if playing && !musicPlaying { stepIndex = 0; stepTimer = 0 }
        musicPlaying = playing
        if !playing { voices.removeAll { $0.bus == .music } }
    }

    func setMusicParameters(gain: Double, tempo: Double, layers: Int) {
        lock.lock(); defer { lock.unlock() }
        targetMusicGain = max(0, min(1.2, gain))
        self.tempo = max(0.5, min(2, tempo))
        activeLayers = layers
    }

    func setVolumes(music: Double, sfx: Double) {
        lock.lock(); defer { lock.unlock() }
        musicVolume = music
        sfxVolume = sfx
    }

    // MARK: Rendering (audio thread)

    func render(frameCount: Int, into output: UnsafeMutablePointer<Float>) {
        lock.lock(); defer { lock.unlock() }
        let dt = 1 / sampleRate
        let smoothing = 1 - exp(-dt / 0.08)

        for frame in 0..<frameCount {
            if musicPlaying && !steps.isEmpty {
                stepTimer -= dt
                if stepTimer <= 0 {
                    triggerMusicStep()
                    stepTimer += stepDuration / tempo
                }
            }
            musicGain += (targetMusicGain * musicVolume - musicGain) * smoothing

            var musicSum = 0.0
            var sfxSum = 0.0
            var index = 0
            while index < voices.count {
                let (value, finished) = advance(&voices[index], dt: dt)
                if voices[index].bus == .music { musicSum += value } else { sfxSum += value }
                if finished {
                    voices.swapAt(index, voices.count - 1)
                    voices.removeLast()
                } else {
                    index += 1
                }
            }
            let mixed = musicSum * musicGain + sfxSum * sfxVolume
            output[frame] = Float(tanh(mixed) * 0.85)
        }
    }

    private func addVoice(_ spec: ToneSpec, bus: AudioBus) {
        guard voices.count < 120 else { return }
        noiseSeed = noiseSeed &* 1_664_525 &+ 1_013_904_223
        voices.append(Voice(spec: spec, bus: bus, time: -spec.delay, noiseState: noiseSeed | 1))
    }

    private func triggerMusicStep() {
        for note in steps[stepIndex] where note.layer < activeLayers {
            addVoice(Self.spec(for: note), bus: .music)
        }
        stepIndex = (stepIndex + 1) % steps.count
    }

    private static func spec(for note: MusicNote) -> ToneSpec {
        let f = ToneSpec.midi(note.midi)
        switch note.instrument {
        case .kick:
            return ToneSpec(frequency: 140, endFrequency: 42, duration: 0.2, volume: 0.55, waveform: .sine, attack: 0.002, decay: 14)
        case .snare:
            return ToneSpec(frequency: 0, duration: 0.16, volume: 0.22, waveform: .noise, attack: 0.002, decay: 22)
        case .hat:
            return ToneSpec(frequency: 0, duration: 0.05, volume: 0.07, waveform: .noise, attack: 0.001, decay: 70)
        case .bass:
            return ToneSpec(frequency: f, duration: 0.24, volume: 0.2, waveform: .triangle, attack: 0.004, decay: 5)
        case .lead:
            return ToneSpec(frequency: f, duration: 0.24, volume: 0.1, waveform: .pulse, attack: 0.004, decay: 5)
        case .arp:
            return ToneSpec(frequency: f, duration: 0.2, volume: 0.07, waveform: .bell, attack: 0.002, decay: 12)
        }
    }

    private func advance(_ voice: inout Voice, dt: Double) -> (Double, Bool) {
        voice.time += dt
        let t = voice.time
        let spec = voice.spec
        if t < 0 { return (0, false) }
        if t >= spec.duration { return (0, true) }

        let progress = t / spec.duration
        var frequency = spec.frequency
        if let end = spec.endFrequency {
            frequency += (end - spec.frequency) * progress
        }
        voice.phase += frequency * dt
        voice.phase -= floor(voice.phase)
        let p = voice.phase

        let raw: Double
        switch spec.waveform {
        case .sine:
            raw = sin(2 * .pi * p)
        case .bell:
            raw = sin(2 * .pi * p) + 0.5 * sin(4 * .pi * p) * exp(-t * 8) + 0.25 * sin(6 * .pi * p) * exp(-t * 14)
        case .triangle:
            raw = 1 - 4 * abs(p - 0.5)
        case .square:
            raw = (p < 0.5 ? 1 : -1) * 0.55
        case .pulse:
            raw = (p < 0.25 ? 1 : -0.33) * 0.7
        case .noise:
            var x = voice.noiseState
            x ^= x << 13; x ^= x >> 17; x ^= x << 5
            voice.noiseState = x
            raw = Double(x) / Double(UInt32.max) * 2 - 1
        }

        var envelope = min(1, t / max(spec.attack, 0.0001))
        envelope *= spec.decay > 0 ? exp(-spec.decay * t) : (1 - progress)
        envelope *= min(1, (spec.duration - t) / 0.006)
        return (raw * envelope * spec.volume, false)
    }

    // MARK: Node factory

    /// 寫在 nonisolated 類別裡，讓 render block 不會被推斷成 MainActor。
    static func makeSourceNode(core: SynthCore, format: AVAudioFormat) -> AVAudioSourceNode {
        AVAudioSourceNode(format: format) { _, _, frameCount, audioBufferList -> OSStatus in
            let buffers = UnsafeMutableAudioBufferListPointer(audioBufferList)
            guard let first = buffers.first?.mData?.assumingMemoryBound(to: Float.self) else { return noErr }
            core.render(frameCount: Int(frameCount), into: first)
            for index in buffers.indices.dropFirst() {
                buffers[index].mData?.copyMemory(from: first, byteCount: Int(frameCount) * MemoryLayout<Float>.size)
            }
            return noErr
        }
    }
}
