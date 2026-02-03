import Foundation
import SwiftUI
import UniformTypeIdentifiers

final class ChimeKitModel: ObservableObject {
    // MARK: - Published Properties
    @Published var audioURL: URL?
    @Published var audioDuration: Double = 0
    @Published var waveformData: [Float] = []
    
    @Published var mode: ChimeMode = .lock
    @Published var loudness: LoudnessPreset = .loud
    
    @Published var trimStart: Double = 0
    @Published var trimEnd: Double = 1
    
    @Published var filename: String = "my_lock_sound"
    
    @Published var isLoadingWaveform = false
    @Published var error: Error?
    
    // MARK: - Computed Properties
    
    var trimmedDuration: Double {
        guard audioDuration > 0 else { return 0 }
        return audioDuration * (trimEnd - trimStart)
    }
    
    var isReadyToExport: Bool {
        audioURL != nil && 
        !filename.isEmpty &&
        filename.isValidTeslaFilename &&
        trimmedDuration > 0
    }
    
    // MARK: - Loading
    
    func loadAudio(from url: URL) async {
        audioURL = url
        filename = url.deletingPathExtension().lastPathComponent
            .replacingOccurrences(of: " ", with: "_")
            .lowercased()
        
        // Sanitize filename
        filename = filename.sanitizedForTesla
        
        do {
            let info = try await AudioEngine.shared.loadAudio(url: url)
            audioDuration = info.duration
            
            // Reset trim
            trimStart = 0
            trimEnd = 1
            
            // Load waveform
            isLoadingWaveform = true
            waveformData = try await AudioEngine.shared.generateWaveform(url: url, samples: 120)
            isLoadingWaveform = false
            
            // Auto-trim for horn mode (first 5 seconds)
            if mode == .horn && audioDuration > 5 {
                trimEnd = 5 / audioDuration
            }
            
        } catch {
            self.error = error
            isLoadingWaveform = false
        }
    }
    
    // MARK: - Filename
    
    func autoFixFilename() {
        filename = filename.sanitizedForTesla
    }
    
    // MARK: - Playback
    
    func playTrimmedPreview(using player: AudioPlayerManager) {
        player.playTrimmedSection(start: trimStart, end: trimEnd, duration: audioDuration)
    }
    
    // MARK: - Snap to Zero Crossings
    
    func snapToZeroCrossings() async {
        guard let url = audioURL else { return }
        
        let startTime = trimStart * audioDuration
        let endTime = trimEnd * audioDuration
        
        do {
            let snapped = try await ZeroCrossingDetector.snapTrimPoints(
                in: url,
                startTime: startTime,
                endTime: endTime
            )
            
            await MainActor.run {
                withAnimation(.spring()) {
                    trimStart = snapped.start / audioDuration
                    trimEnd = snapped.end / audioDuration
                }
            }
        } catch {
            // Silently fail - zero crossing is optional optimization
        }
    }
    
    // MARK: - Export
    
    func export() async throws {
        guard let inputURL = audioURL else {
            throw AudioExportError.invalidAsset
        }
        
        // Create temporary output URL
        let tempDir = FileManager.default.temporaryDirectory
        let outputURL = tempDir.appendingPathComponent(filename).appendingPathExtension("m4a")
        
        // Remove existing file if needed
        try? FileManager.default.removeItem(at: outputURL)
        
        let config = AudioProcessConfig(
            mode: mode,
            loudness: loudness,
            trimStart: trimStart * audioDuration,
            trimEnd: trimEnd * audioDuration,
            fadeInMs: 20,
            fadeOutMs: 20
        )
        
        try await AudioEngine.shared.export(
            inputURL: inputURL,
            outputURL: outputURL,
            config: config
        )
        
        // Present share sheet
        await MainActor.run {
            presentShareSheet(for: outputURL)
        }
    }
    
    @MainActor
    private func presentShareSheet(for url: URL) {
        guard let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
              let rootViewController = windowScene.windows.first?.rootViewController else {
            return
        }
        
        let activityVC = UIActivityViewController(
            activityItems: [url],
            applicationActivities: nil
        )
        
        // Exclude some activities
        activityVC.excludedActivityTypes = [
            .postToFacebook,
            .postToTwitter,
            .postToWeibo,
            .message,
            .mail,
            .print,
            .assignToContact,
            .saveToCameraRoll,
            .addToReadingList,
            .postToFlickr,
            .postToVimeo,
            .postToTencentWeibo,
            .airDrop
        ]
        
        rootViewController.present(activityVC, animated: true)
    }
}

// MARK: - Chime Mode

enum ChimeMode: String, CaseIterable, Identifiable {
    case lock
    case horn
    
    var id: String { rawValue }
    
    var label: String {
        switch self {
        case .lock: return "Lock Sound"
        case .horn: return "Horn"
        }
    }
    
    var recommendedMaxSeconds: Double {
        switch self {
        case .lock: return 2.0
        case .horn: return 5.0
        }
    }
}

// MARK: - Filename Validation

extension String {
    var isValidTeslaFilename: Bool {
        // Allowed: a-z, 0-9, ., -, _
        let allowed = CharacterSet(charactersIn: "abcdefghijklmnopqrstuvwxyz0123456789._-")
        return self.rangeOfCharacter(from: allowed.inverted) == nil && !self.isEmpty
    }
    
    var sanitizedForTesla: String {
        let allowed = CharacterSet(charactersIn: "abcdefghijklmnopqrstuvwxyz0123456789._-")
        return self.lowercased()
            .replacingOccurrences(of: " ", with: "_")
            .components(separatedBy: allowed.inverted)
            .joined()
    }
}
