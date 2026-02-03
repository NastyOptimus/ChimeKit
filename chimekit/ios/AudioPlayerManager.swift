import Foundation
import AVFoundation
import Combine

@MainActor
final class AudioPlayerManager: ObservableObject {
    @Published var isPlaying = false
    @Published var currentTime: Double = 0
    @Published var duration: Double = 0
    
    private var player: AVAudioPlayer?
    private var timer: Timer?
    private var url: URL?
    
    var onPlaybackFinished: (() -> Void)?
    
    func load(url: URL) async throws {
        self.url = url
        
        // Security-scoped resource access
        guard url.startAccessingSecurityScopedResource() else {
            throw AudioExportError.invalidAsset
        }
        defer { url.stopAccessingSecurityScopedResource() }
        
        let data = try Data(contentsOf: url)
        player = try AVAudioPlayer(data: data)
        player?.prepareToPlay()
        duration = player?.duration ?? 0
        currentTime = 0
    }
    
    func play(from startTime: Double? = nil, to endTime: Double? = nil) {
        guard let player = player else { return }
        
        if let start = startTime {
            player.currentTime = start
            currentTime = start
        }
        
        player.play()
        isPlaying = true
        
        // Setup timer for progress updates
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 0.05, repeats: true) { [weak self] _ in
            guard let self = self else { return }
            self.currentTime = player.currentTime
            
            if let end = endTime, player.currentTime >= end {
                self.stop()
                self.onPlaybackFinished?()
            }
            
            if !player.isPlaying {
                self.isPlaying = false
                self.timer?.invalidate()
            }
        }
    }
    
    func pause() {
        player?.pause()
        isPlaying = false
        timer?.invalidate()
    }
    
    func stop() {
        player?.stop()
        player?.currentTime = 0
        isPlaying = false
        timer?.invalidate()
        currentTime = 0
    }
    
    func seek(to time: Double) {
        player?.currentTime = time
        currentTime = time
    }
    
    func playTrimmedSection(start: Double, end: Double, duration: Double) {
        let actualStart = start * duration
        let actualEnd = end * duration
        play(from: actualStart, to: actualEnd)
    }
    
    deinit {
        timer?.invalidate()
    }
}
