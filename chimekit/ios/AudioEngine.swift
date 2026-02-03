import Foundation
import AVFoundation
import Accelerate

enum AudioExportError: Error {
    case invalidAsset
    case exportFailed
    case invalidTimeRange
    case fileWriteFailed
    case normalizationFailed
}

struct AudioProcessConfig {
    var mode: ChimeMode = .lock
    var loudness: LoudnessPreset = .loud
    var trimStart: Double = 0
    var trimEnd: Double?
    var fadeInMs: Double = 20
    var fadeOutMs: Double = 20
    var enableNormalization: Bool = true
}

actor AudioEngine {
    static let shared = AudioEngine()
    
    private init() {}
    
    // MARK: - Load Audio
    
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
    
    // MARK: - Export with Normalization
    
    func export(
        inputURL: URL,
        outputURL: URL,
        config: AudioProcessConfig
    ) async throws {
        let asset = AVAsset(url: inputURL)
        
        // Step 1: Create composition with trim
        guard let composition = try await createComposition(from: asset, config: config) else {
            throw AudioExportError.invalidAsset
        }
        
        // Step 2: Analyze loudness if normalization enabled
        var loudnessGain: Float = 1.0
        if config.enableNormalization {
            loudnessGain = try await analyzeAndComputeGain(for: composition, targetLoudness: -14)
        }
        
        // Step 3: Apply gain and export
        try await exportWithGain(
            composition: composition,
            outputURL: outputURL,
            gain: loudnessGain,
            config: config
        )
    }
    
    // MARK: - Loudness Analysis
    
    private func analyzeAndComputeGain(for composition: AVMutableComposition, targetLoudness: Float) async throws -> Float {
        // Export to temporary file for analysis
        let tempURL = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".caf")
        defer { try? FileManager.default.removeItem(at: tempURL) }
        
        guard let exportSession = AVAssetExportSession(asset: composition, presetName: AVAssetExportPresetPassthrough) else {
            throw AudioExportError.exportFailed
        }
        
        exportSession.outputURL = tempURL
        exportSession.outputFileType = .caf
        await exportSession.export()
        
        guard exportSession.status == .completed else {
            throw AudioExportError.normalizationFailed
        }
        
        // Analyze RMS
        let asset = AVAsset(url: tempURL)
        let rms = try await calculateRMS(for: asset)
        
        // Calculate gain needed (target -14 LUFS approximates to RMS of 0.1 for music)
        let targetRMS: Float = 0.1
        let gain = targetRMS / max(rms, 0.001)
        
        // Limit gain to prevent extreme amplification of quiet files
        return min(gain, 10.0)
    }
    
    private func calculateRMS(for asset: AVAsset) async throws -> Float {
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
        
        let trackOutput = AVAssetReaderTrackOutput(track: audioTrack, outputSettings: outputSettings)
        reader.add(trackOutput)
        reader.startReading()
        
        var sumOfSquares: Float = 0
        var sampleCount: UInt64 = 0
        
        while let buffer = trackOutput.copyNextSampleBuffer() {
            guard let blockBuffer = CMSampleBufferGetDataBuffer(buffer) else { continue }
            
            var lengthAtOffset: Int = 0
            var totalLength: Int = 0
            var dataPointer: UnsafeMutablePointer<Int8>?
            
            if CMBlockBufferGetDataPointer(blockBuffer, atOffset: 0, lengthAtOffsetOut: &lengthAtOffset, totalLengthOut: &totalLength, dataPointerOut: &dataPointer) == noError {
                guard let data = dataPointer else { continue }
                let samples = UnsafeMutableBufferPointer<Int16>(start: UnsafeMutablePointer<Int16>(OpaquePointer(data)), count: totalLength / 2)
                
                for sample in samples {
                    let normalized = Float(sample) / Float(Int16.max)
                    sumOfSquares += normalized * normalized
                    sampleCount += 1
                }
            }
            CMSampleBufferInvalidate(buffer)
        }
        
        guard sampleCount > 0 else { return 0 }
        return sqrt(sumOfSquares / Float(sampleCount))
    }
    
    // MARK: - Composition & Export
    
    private func createComposition(from asset: AVAsset, config: AudioProcessConfig) async throws -> AVMutableComposition? {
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
        
        try compositionTrack.insertTimeRange(timeRange, of: audioTrack, at: .zero)
        
        // For horn mode, limit to 5 seconds
        if config.mode == .horn {
            let maxDuration = CMTime(seconds: 5, preferredTimescale: 600)
            if composition.duration > maxDuration {
                compositionTrack.removeTimeRange(CMTimeRange(start: maxDuration, end: composition.duration))
            }
        }
        
        return composition
    }
    
    private func exportWithGain(
        composition: AVMutableComposition,
        outputURL: URL,
        gain: Float,
        config: AudioProcessConfig
    ) async throws {
        guard let exportSession = AVAssetExportSession(
            asset: composition,
            presetName: AVAssetExportPresetAppleM4A
        ) else {
            throw AudioExportError.exportFailed
        }
        
        exportSession.outputURL = outputURL
        exportSession.outputFileType = .m4a
        exportSession.audioTimePitchAlgorithm = .timeDomain
        
        // Apply volume adjustment (normalization gain + loudness preset)
        let audioMix = createAudioMix(for: composition, gain: gain, config: config)
        exportSession.audioMix = audioMix
        
        await exportSession.export()
        
        if exportSession.status != .completed {
            throw AudioExportError.exportFailed
        }
    }
    
    private func createAudioMix(for composition: AVMutableComposition, gain: Float, config: AudioProcessConfig) -> AVMutableAudioMix? {
        guard let track = composition.tracks(withMediaType: .audio).first else { return nil }
        
        let audioMix = AVMutableAudioMix()
        let mixInput = AVMutableAudioMixInputParameters(track: track)
        
        // Calculate final volume (normalization gain + user loudness preset)
        let presetGain = pow(10, config.loudness.gainDb / 20)
        let finalVolume = min(gain * Float(presetGain), 2.0) // Cap at 2x
        
        let duration = composition.duration.seconds
        
        // Set base volume
        mixInput.setVolume(finalVolume, at: .zero)
        
        // Apply fade in
        if config.fadeInMs > 0 && duration > (config.fadeInMs / 1000) {
            let fadeEnd = CMTime(seconds: config.fadeInMs / 1000, preferredTimescale: 600)
            mixInput.setVolumeRamp(fromStartVolume: 0, toEndVolume: finalVolume, timeRange: CMTimeRange(start: .zero, end: fadeEnd))
        }
        
        // Apply fade out
        if config.fadeOutMs > 0 && duration > (config.fadeOutMs / 1000) {
            let fadeStart = CMTime(seconds: duration - (config.fadeOutMs / 1000), preferredTimescale: 600)
            mixInput.setVolumeRamp(fromStartVolume: finalVolume, toEndVolume: 0, timeRange: CMTimeRange(start: fadeStart, end: composition.duration))
        }
        
        audioMix.inputParameters = [mixInput]
        return audioMix
    }
    
    // MARK: - Waveform Generation
    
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
        
        let trackOutput = AVAssetReaderTrackOutput(track: audioTrack, outputSettings: outputSettings)
        reader.add(trackOutput)
        reader.startReading()
        
        var amplitudes: [Float] = []
        let sampleCount = samples
        var currentSample = 0
        var sum: Float = 0
        var count = 0
        
        let totalFrames = try await asset.load(.duration).seconds * 44100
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
        
        while amplitudes.count < sampleCount {
            amplitudes.append(amplitudes.last ?? 0)
        }
        
        return amplitudes
    }
}
