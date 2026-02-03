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
    @Published var enableNormalization: Bool = true
    
    @Published var trimStart: Double = 0
    @Published var trimEnd: Double = 1
    
    @Published var filename: String = "my_lock_sound"
    @Published var filenameValidation: FilenameValidator.Result = .ok
    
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
        filenameValidation.isOk &&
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
        filenameValidation = FilenameValidator.validate(filename)
        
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
    
    // MARK: - Filename Validation
    
    func validateFilename() {
        filenameValidation = FilenameValidator.validate(filename)
    }
    
    func autoFixFilename() {
        filename = filename.sanitizedForTesla
        validateFilename()
    }
    
    // MARK: - Playback
    
    func playTrimmedPreview(using player: AudioPlayerManager) {
        guard let url = audioURL else { return }
        let startTime = trimStart * audioDuration
        let endTime = trimEnd * audioDuration
        player.play(url: url, startTime: startTime, endTime: endTime)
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
        
        // Validate filename one more time
        validateFilename()
        guard filenameValidation.isOk else {
            throw AudioExportError.fileWriteFailed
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
            fadeOutMs: 20,
            enableNormalization: enableNormalization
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
        
        // Only show relevant activities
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
            .postToTencentWeibo
        ]
        
        // Present from a popover on iPad
        if let popover = activityVC.popoverPresentationController {
            popover.sourceView = rootViewController.view
            popover.sourceRect = CGRect(x: rootViewController.view.bounds.midX, y: rootViewController.view.bounds.midY, width: 0, height: 0)
            popover.permittedArrowDirections = []
        }
        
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

enum FilenameValidator {
    enum Result {
        case ok
        case empty
        case invalidCharacters
        case tooLong
        
        var isOk: Bool {
            if case .ok = self { return true }
            return false
        }
        
        var message: String {
            switch self {
            case .ok:
                return "Ready to export"
            case .empty:
                return "Filename cannot be empty"
            case .invalidCharacters:
                return "Only a-z, 0-9, hyphens, underscores, and periods allowed"
            case .tooLong:
                return "Filename too long (max 48 characters)"
            }
        }
    }
    
    static func validate(_ filename: String) -> Result {
        if filename.isEmpty {
            return .empty
        }
        
        if filename.count > 48 {
            return .tooLong
        }
        
        let allowed = CharacterSet(charactersIn: "abcdefghijklmnopqrstuvwxyz0123456789._-")
        if filename.rangeOfCharacter(from: allowed.inverted) != nil {
            return .invalidCharacters
        }
        
        return .ok
    }
}

// MARK: - String Extensions

extension String {
    var isValidTeslaFilename: Bool {
        FilenameValidator.validate(self).isOk
    }
    
    var sanitizedForTesla: String {
        let allowed = CharacterSet(charactersIn: "abcdefghijklmnopqrstuvwxyz0123456789._-")
        return self.lowercased()
            .replacingOccurrences(of: " ", with: "_")
            .components(separatedBy: allowed.inverted)
            .joined()
            .prefix(48)
            .description
    }
}
