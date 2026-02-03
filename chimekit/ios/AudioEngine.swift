import Foundation
import AVFoundation

enum AudioExportError: Error {
    case invalidAsset
    case exportFailed
    case invalidTimeRange
    case fileWriteFailed
}

struct AudioProcessConfig {
    var mode: ChimeMode = .lock
    var loudness: LoudnessPreset = .loud
    var trimStart: Double = 0
    var trimEnd: Double?
    var fadeInMs: Double = 20
    var fadeOutMs: Double = 20
}

actor AudioEngine {
    static let shared = AudioEngine()
    
    private init() {}
    
    /// Load audio file and get basic info
    func loadAudio(url: URL) async throws -> (duration: Double, sampleRate: Double) {
        let asset = AVAsset(url: url)
        
        guard let audioTrack = try await asset.loadTracks(withMediaType: .audio).first else {
            throw AudioExportError.invalidAsset
        }
        
        let duration = try await asset.load(.duration)
        let formatDesc = try await audioTrack.load(.formatDescriptions).first as! CMAudioFormatDescription
        let streamDesc = CMAudioFormatDescriptionGetStreamDescription(formatDesc)!
        
        return (
            duration: duration.seconds,
            sampleRate: streamDesc.pointee.mSampleRate
        )
    }
    
    /// Export processed audio for Tesla
    func export(
        inputURL: URL,
        outputURL: URL,
        config: AudioProcessConfig
    ) async throws {
        let asset = AVAsset(url: inputURL)
        
        guard let composition = try await createComposition(
            from: asset,
            config: config
        ) else {
            throw AudioExportError.invalidAsset
        }
        
        // Setup export session
        guard let exportSession = AVAssetExportSession(
            asset: composition,
            presetName: AVAssetExportPresetAppleM4A
        ) else {
            throw AudioExportError.exportFailed
        }
        
        exportSession.outputURL = outputURL
        exportSession.outputFileType = .m4a
        exportSession.audioTimePitchAlgorithm = .timeDomain
        
        // Apply volume adjustment based on loudness preset
        let audioMix = createAudioMix(for: composition, config: config)
        exportSession.audioMix = audioMix
        
        await exportSession.export()
        
        if exportSession.status != .completed {
            throw AudioExportError.exportFailed
        }
    }
    
    private func createComposition(
        from asset: AVAsset,
        config: AudioProcessConfig
    ) async throws -> AVMutableComposition? {
        let composition = AVMutableComposition()
        
        guard let audioTrack = try await asset.loadTracks(withMediaType: .audio).first,
              let compositionTrack = composition.addMutableTrack(
                withMediaType: .audio,
                preferredTrackID: kCMPersistentTrackID_Invalid
              ) else {
            return nil
        }
        
        let duration = try await asset.load(.duration)
        let trimEnd = config.trimEnd.map { CMTime(seconds: $0, preferredTimescale: 600) } ?? duration
        let trimStart = CMTime(seconds: config.trimStart, preferredTimescale: 600)
        let timeRange = CMTimeRange(start: trimStart, end: trimEnd)
        
        try compositionTrack.insertTimeRange(
            timeRange,
            of: audioTrack,
            at: .zero
        )
        
        // For horn mode, limit to 5 seconds
        if config.mode == .horn {
            let maxDuration = CMTime(seconds: 5, preferredTimescale: 600)
            if composition.duration > maxDuration {
                compositionTrack.removeTimeRange(
                    CMTimeRange(start: maxDuration, end: composition.duration)
                )
            }
        }
        
        return composition
    }
    
    private func createAudioMix(
        for composition: AVMutableComposition,
        config: AudioProcessConfig
    ) -> AVMutableAudioMix? {
        guard let track = composition.tracks(withMediaType: .audio).first else {
            return nil
        }
        
        let audioMix = AVMutableAudioMix()
        let mixInput = AVMutableAudioMixInputParameters(track: track)
        
        // Calculate volume multiplier from dB
        let volumeMultiplier = pow(10, config.loudness.gainDb / 20)
        let finalVolume = min(volumeMultiplier, 2.0) // Cap at 2x to prevent extreme clipping
        
        let duration = composition.duration.seconds
        
        // Set base volume
        mixInput.setVolume(finalVolume, at: .zero)
        
        // Apply fade in
        if config.fadeInMs > 0 && duration > (config.fadeInMs / 1000) {
            let fadeEnd = CMTime(seconds: config.fadeInMs / 1000, preferredTimescale: 600)
            mixInput.setVolumeRamp(
                fromStartVolume: 0,
                toEndVolume: finalVolume,
                timeRange: CMTimeRange(start: .zero, end: fadeEnd)
            )
        }
        
        // Apply fade out
        if config.fadeOutMs > 0 && duration > (config.fadeOutMs / 1000) {
            let fadeStart = CMTime(seconds: duration - (config.fadeOutMs / 1000), preferredTimescale: 600)
            mixInput.setVolumeRamp(
                fromStartVolume: finalVolume,
                toEndVolume: 0,
                timeRange: CMTimeRange(start: fadeStart, end: composition.duration)
            )
        }
        
        audioMix.inputParameters = [mixInput]
        return audioMix
    }
    
    /// Generate waveform data for visualization
    func generateWaveform(url: URL, samples: Int = 100) async throws -> [Float] {
        let asset = AVAsset(url: url)
        guard let audioTrack = try await asset.loadTracks(withMediaType: .audio).first else {
            throw AudioExportError.invalidAsset
        }
        
        let reader = try AVAssetReader(asset: asset)
        let outputSettings: [String: Any] = [
            AVFormatIDKey: Int(kAudioFormatLinearPCM),
            AVLinearPCMBitDepthKey: 16,
            AVLinearPCMIsBigEndianKey: false,
            AVLinearPCMIsFloatKey: false,
            AVLinearPCMIsNonInterleaved: false
        ]
        
        let trackOutput = AVAssetReaderTrackOutput(
            track: audioTrack,
            outputSettings: outputSettings
        )
        reader.add(trackOutput)
        reader.startReading()
        
        var amplitudes: [Float] = []
        let sampleCount = samples
        var currentSample = 0
        var sum: Float = 0
        var count = 0
        
        let totalFrames = try await asset.load(.duration).seconds * 44100 // Approximate
        let framesPerSample = Int(totalFrames) / sampleCount
        
        while let buffer = trackOutput.copyNextSampleBuffer() {
            guard let blockBuffer = CMSampleBufferGetDataBuffer(buffer) else { continue }
            
            var lengthAtOffset: Int = 0
            var totalLength: Int = 0
            var dataPointer: UnsafeMutablePointer<Int8>?
            
            if CMBlockBufferGetDataPointer(blockBuffer, atOffset: 0, lengthAtOffsetOut: &lengthAtOffset, totalLengthOut: &totalLength, dataPointerOut: &dataPointer) == noError {
                guard let data = dataPointer else { continue }
                let samples = UnsafeMutableBufferPointer<Int16>(start: UnsafeMutablePointer<Int16>(OpaquePointer(data)), count: totalLength / 2)
                
                for sample in samples {
                    let amplitude = abs(Float(sample)) / Float(Int16.max)
                    sum += amplitude
                    count += 1
                    
                    if count >= framesPerSample {
                        amplitudes.append(sum / Float(count))
                        sum = 0
                        count = 0
                        currentSample += 1
                        
                        if currentSample >= sampleCount {
                            CMSampleBufferInvalidate(buffer)
                            reader.cancelReading()
                            return amplitudes
                        }
                    }
                }
            }
            CMSampleBufferInvalidate(buffer)
        }
        
        // Fill remaining with last value or zero
        while amplitudes.count < sampleCount {
            amplitudes.append(amplitudes.last ?? 0)
        }
        
        return amplitudes
    }
}
