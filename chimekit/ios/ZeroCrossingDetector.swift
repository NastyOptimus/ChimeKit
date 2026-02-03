import Foundation
import AVFoundation

actor ZeroCrossingDetector {
    /// Find the nearest zero crossing to the given time
    /// Returns a time offset that can be added to the original time
    static func findNearestZeroCrossing(
        in url: URL,
        near time: Double,
        searchWindow: Double = 0.1 // Search 100ms before/after
    ) async throws -> Double {
        let asset = AVAsset(url: url)
        guard let audioTrack = try await asset.loadTracks(withMediaType: .audio).first else {
            throw AudioExportError.invalidAsset
        }
        
        // Read audio samples around the target time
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
        
        // Calculate time range to read
        let duration = try await asset.load(.duration).seconds
        let searchStart = max(0, time - searchWindow)
        let searchEnd = min(duration, time + searchWindow)
        
        let startTime = CMTime(seconds: searchStart, preferredTimescale: 600)
        reader.timeRange = CMTimeRange(
            start: startTime,
            end: CMTime(seconds: searchEnd, preferredTimescale: 600)
        )
        
        reader.startReading()
        
        var samples: [Int16] = []
        let targetSampleOffset = Int((time - searchStart) * 44100) // Assuming 44.1kHz
        
        // Collect samples
        while let buffer = trackOutput.copyNextSampleBuffer() {
            guard let blockBuffer = CMSampleBufferGetDataBuffer(buffer) else { continue }
            
            var lengthAtOffset: Int = 0
            var totalLength: Int = 0
            var dataPointer: UnsafeMutablePointer<Int8>?
            
            if CMBlockBufferGetDataPointer(
                blockBuffer,
                atOffset: 0,
                lengthAtOffsetOut: &lengthAtOffset,
                totalLengthOut: &totalLength,
                dataPointerOut: &dataPointer
            ) == noError, let data = dataPointer {
                let sampleBuffer = UnsafeMutableBufferPointer<Int16>(
                    start: UnsafeMutablePointer<Int16>(OpaquePointer(data)),
                    count: totalLength / 2
                )
                samples.append(contentsOf: sampleBuffer)
            }
            
            CMSampleBufferInvalidate(buffer)
        }
        
        // Find zero crossings near target
        guard targetSampleOffset < samples.count else { return 0 }
        
        // Search outward from target
        var bestOffset = 0
        var bestDistance = Int.max
        
        // Search range: ±500 samples (~11ms at 44.1kHz)
        let searchSamples = 500
        let startSearch = max(0, targetSampleOffset - searchSamples)
        let endSearch = min(samples.count - 1, targetSampleOffset + searchSamples)
        
        for i in startSearch..<endSearch {
            let current = samples[i]
            let next = samples[i + 1]
            
            // Zero crossing detected: sign change or actual zero
            if (current > 0 && next <= 0) || (current < 0 && next >= 0) || current == 0 {
                let distance = abs(i - targetSampleOffset)
                if distance < bestDistance {
                    bestDistance = distance
                    bestOffset = i - targetSampleOffset
                }
            }
        }
        
        // Convert sample offset back to time
        return Double(bestOffset) / 44100.0
    }
    
    /// Snap both trim points to zero crossings
    static func snapTrimPoints(
        in url: URL,
        startTime: Double,
        endTime: Double
    ) async throws -> (start: Double, end: Double) {
        async let startAdjustment = findNearestZeroCrossing(in: url, near: startTime)
        async let endAdjustment = findNearestZeroCrossing(in: url, near: endTime)
        
        let startAdj = try await startAdjustment
        let endAdj = try await endAdjustment
        
        return (
            start: max(0, startTime + startAdj),
            end: max(startTime + startAdj + 0.01, endTime + endAdj)
        )
    }
}
