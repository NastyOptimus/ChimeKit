import Foundation
import AVFoundation

enum SoundPreset: String, CaseIterable, Identifiable {
    case classicChime
    case sciFiBeep
    case cartoonHonk
    case retroGame
    case subtleClick
    case movieTrailer
    
    var id: String { rawValue }
    
    var displayName: String {
        switch self {
        case .classicChime: return "Classic Chime"
        case .sciFiBeep: return "Sci-Fi Beep"
        case .cartoonHonk: return "Cartoon Honk"
        case .retroGame: return "Retro Game"
        case .subtleClick: return "Subtle Click"
        case .movieTrailer: return "Movie Trailer"
        }
    }
    
    var icon: String {
        switch self {
        case .classicChime: return "bell.fill"
        case .sciFiBeep: return "sparkles"
        case .cartoonHonk: return "car.fill"
        case .retroGame: return "gamecontroller.fill"
        case .subtleClick: return "lock.fill"
        case .movieTrailer: return "film.fill"
        }
    }
    
    var description: String {
        switch self {
        case .classicChime: return "Elegant bell tone"
        case .sciFiBeep: return "Futuristic chirp"
        case .cartoonHonk: return "Playful squeeze"
        case .retroGame: return "8-bit coin sound"
        case .subtleClick: return "Minimal lock click"
        case .movieTrailer: return "Dramatic brass"
        }
    }
    
    var duration: Double {
        switch self {
        case .classicChime: return 1.5
        case .sciFiBeep: return 0.8
        case .cartoonHonk: return 0.5
        case .retroGame: return 0.6
        case .subtleClick: return 0.3
        case .movieTrailer: return 2.0
        }
    }
}

actor PresetSoundGenerator {
    static let shared = PresetSoundGenerator()
    
    func generate(_ preset: SoundPreset) async throws -> URL {
        let format = AVAudioFormat(
            commonFormat: .pcmFormatFloat32,
            sampleRate: 44100,
            channels: 1,
            interleaved: false
        )!
        
        let frameCount = AVAudioFrameCount(preset.duration * 44100)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount) else {
            throw AudioExportError.invalidAsset
        }
        buffer.frameLength = frameCount
        
        let data = buffer.floatChannelData![0]
        
        switch preset {
        case .classicChime:
            generateClassicChime(in: data, frameCount: Int(frameCount))
        case .sciFiBeep:
            generateSciFiBeep(in: data, frameCount: Int(frameCount))
        case .cartoonHonk:
            generateCartoonHonk(in: data, frameCount: Int(frameCount))
        case .retroGame:
            generateRetroGame(in: data, frameCount: Int(frameCount))
        case .subtleClick:
            generateSubtleClick(in: data, frameCount: Int(frameCount))
        case .movieTrailer:
            generateMovieTrailer(in: data, frameCount: Int(frameCount))
        }
        
        // Export to temp file
        let tempURL = FileManager.default.temporaryDirectory
            .appendingPathComponent(preset.rawValue)
            .appendingPathExtension("m4a")
        
        try await exportBuffer(buffer, to: tempURL)
        
        return tempURL
    }
    
    private func generateClassicChime(in data: UnsafeMutablePointer<Float>, frameCount: Int) {
        let sampleRate: Double = 44100
        for i in 0..<frameCount {
            let t = Double(i) / sampleRate
            let envelope = exp(-t * 2.0) // Decay
            let freq = 880.0 // A5 note
            data[i] = Float(sin(2.0 * .pi * freq * t) * envelope * 0.5)
        }
    }
    
    private func generateSciFiBeep(in data: UnsafeMutablePointer<Float>, frameCount: Int) {
        let sampleRate: Double = 44100
        for i in 0..<frameCount {
            let t = Double(i) / sampleRate
            let envelope = t < 0.05 ? t / 0.05 : exp(-(t - 0.05) * 10.0)
            let freq = 2000.0 - (t * 1000.0) // Sweep down
            data[i] = Float(sin(2.0 * .pi * freq * t) * envelope * 0.4)
        }
    }
    
    private func generateCartoonHonk(in data: UnsafeMutablePointer<Float>, frameCount: Int) {
        let sampleRate: Double = 44100
        for i in 0..<frameCount {
            let t = Double(i) / sampleRate
            let envelope = 1.0
            let freq = 400.0 + sin(t * 30.0) * 100.0 // Wobbly
            data[i] = Float(sin(2.0 * .pi * freq * t) * envelope * 0.6)
        }
    }
    
    private func generateRetroGame(in data: UnsafeMutablePointer<Float>, frameCount: Int) {
        let sampleRate: Double = 44100
        for i in 0..<frameCount {
            let t = Double(i) / sampleRate
            let envelope = exp(-t * 5.0)
            // Arpeggio: C-E-G
            let note = Int(t * 12) % 3
            let freqs = [523.25, 659.25, 783.99]
            let freq = freqs[note]
            data[i] = Float(sin(2.0 * .pi * freq * t) * envelope * 0.4)
        }
    }
    
    private func generateSubtleClick(in data: UnsafeMutablePointer<Float>, frameCount: Int) {
        let sampleRate: Double = 44100
        for i in 0..<frameCount {
            let t = Double(i) / sampleRate
            let envelope = exp(-t * 20.0)
            // Short noise burst
            let noise = Float.random(in: -1...1)
            let filtered = noise * Float(sin(2.0 * .pi * 2000.0 * t))
            data[i] = filtered * Float(envelope) * 0.5
        }
    }
    
    private func generateMovieTrailer(in data: UnsafeMutablePointer<Float>, frameCount: Int) {
        let sampleRate: Double = 44100
        for i in 0..<frameCount {
            let t = Double(i) / sampleRate
            let envelope = t < 0.1 ? t / 0.1 : 1.0
            // Brass-like with harmonics
            let freq = 220.0
            var sample = sin(2.0 * .pi * freq * t)
            sample += 0.5 * sin(2.0 * .pi * freq * 2 * t)
            sample += 0.25 * sin(2.0 * .pi * freq * 3 * t)
            data[i] = Float(sample * envelope * 0.3)
        }
    }
    
    private func exportBuffer(_ buffer: AVAudioPCMBuffer, to url: URL) async throws {
        // Convert to AVAudioFile for export
        let engine = AVAudioEngine()
        let player = AVAudioPlayerNode()
        engine.attach(player)
        engine.connect(player, to: engine.mainMixerNode, format: buffer.format)
        
        // For simplicity, write raw PCM then convert
        // In production, you'd use proper AAC encoding
        let audioFile = try AVAudioFile(
            forWriting: url,
            settings: [
                AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
                AVSampleRateKey: 44100,
                AVNumberOfChannelsKey: 1
            ]
        )
        
        try audioFile.write(from: buffer)
    }
}
