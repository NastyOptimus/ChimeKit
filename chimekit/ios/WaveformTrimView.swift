import SwiftUI

struct WaveformTrimView: View {
    let amplitudes: [Float]
    var trimStart: Double = 0
    var trimEnd: Double = 1
    var playheadPosition: Double = 0
    var onTrimChanged: ((Double, Double)) -> Void = { _ in }
    var onPlayheadChanged: ((Double)) -> Void = { _ in }
    
    @State private var isDraggingStart = false
    @State private var isDraggingEnd = false
    @State private var isDraggingPlayhead = false
    
    private let barWidth: CGFloat = 3
    private let barSpacing: CGFloat = 1
    
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                // Background
                RoundedRectangle(cornerRadius: 8)
                    .fill(Color.white.opacity(0.03))
                
                // Waveform
                waveformBars(in: geometry)
                
                // Trim overlay
                trimOverlay(in: geometry.size)
                
                // Trim handles
                trimHandles(in: geometry.size)
                
                // Playhead
                playhead(in: geometry.size)
            }
            .contentShape(Rectangle())
            .gesture(
                DragGesture()
                    .onChanged { value in
                        let position = Double(value.location.x / geometry.size.width)
                        onPlayheadChanged(max(0, min(1, position)))
                    }
            )
        }
    }
    
    private func waveformBars(in geometry: GeometryProxy) -> some View {
        HStack(spacing: barSpacing) {
            ForEach(0..<amplitudes.count, id: \.self) { index in
                WaveformBarEnhanced(
                    amplitude: CGFloat(amplitudes[index]),
                    isInTrimRange: isInTrimRange(index: index, total: amplitudes.count)
                )
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(.horizontal, 4)
    }
    
    private func isInTrimRange(index: Int, total: Int) -> Bool {
        let position = Double(index) / Double(total)
        return position >= trimStart && position <= trimEnd
    }
    
    private func trimOverlay(in size: CGSize) -> some View {
        HStack(spacing: 0) {
            Rectangle()
                .fill(Color.black.opacity(0.7))
                .frame(width: CGFloat(trimStart) * size.width)
            
            Rectangle()
                .fill(Color.clear)
                .frame(width: CGFloat(trimEnd - trimStart) * size.width)
            
            Rectangle()
                .fill(Color.black.opacity(0.7))
                .frame(width: CGFloat(1 - trimEnd) * size.width)
        }
    }
    
    private func trimHandles(in size: CGSize) -> some View {
        ZStack {
            // Start handle
            trimHandle(at: CGFloat(trimStart), in: size, isStart: true)
                .gesture(
                    DragGesture()
                        .onChanged { value in
                            let newStart = max(0, min(trimEnd - 0.05, Double(value.location.x / size.width)))
                            onTrimChanged((newStart, trimEnd))
                        }
                )
            
            // End handle
            trimHandle(at: CGFloat(trimEnd), in: size, isStart: false)
                .gesture(
                    DragGesture()
                        .onChanged { value in
                            let newEnd = max(trimStart + 0.05, min(1, Double(value.location.x / size.width)))
                            onTrimChanged((trimStart, newEnd))
                        }
                )
        }
    }
    
    private func trimHandle(at position: CGFloat, in size: CGSize, isStart: Bool) -> some View {
        ZStack {
            // Glow line
            Rectangle()
                .fill(SpaceXTheme.accent)
                .frame(width: 2, height: size.height)
                .shadow(color: SpaceXTheme.accent, radius: 4)
            
            // Handle knob
            Circle()
                .fill(SpaceXTheme.accent)
                .frame(width: 24, height: 24)
                .shadow(color: SpaceXTheme.accentGlow, radius: 8)
            
            // Icon
            Image(systemName: isStart ? "chevron.left" : "chevron.right")
                .font(.system(size: 10, weight: .bold))
                .foregroundColor(.white)
        }
        .position(x: position * size.width, y: size.height / 2)
        .contentShape(Circle().size(width: 44, height: 44))
    }
    
    private func playhead(in size: CGSize) -> some View {
        ZStack {
            Rectangle()
                .fill(Color.white)
                .frame(width: 2, height: size.height)
                .shadow(color: Color.white.opacity(0.5), radius: 2)
            
            Circle()
                .fill(Color.white)
                .frame(width: 12, height: 12)
                .shadow(color: Color.white.opacity(0.3), radius: 4)
        }
        .position(x: CGFloat(playheadPosition) * size.width, y: size.height / 2)
    }
}

struct WaveformBarEnhanced: View {
    let amplitude: CGFloat
    let isInTrimRange: Bool
    
    var body: some View {
        RoundedRectangle(cornerRadius: 1.5)
            .fill(isInTrimRange ? gradient : Color.white.opacity(0.15))
            .frame(width: 3)
            .frame(height: max(4, amplitude * 90))
    }
    
    private var gradient: LinearGradient {
        LinearGradient(
            colors: [SpaceXTheme.accent, SpaceXTheme.accent.opacity(0.7)],
            startPoint: .top,
            endPoint: .bottom
        )
    }
}

// MARK: - Transport Controls

struct TransportControls: View {
    @ObservedObject var player: AudioPlayerManager
    let onPlayTrimmed: () -> Void
    let onPlayFull: () -> Void
    
    var body: some View {
        HStack(spacing: SpaceXTheme.spacingLG) {
            // Time display
            VStack(alignment: .leading, spacing: 2) {
                Text(formattedTime(player.currentTime))
                    .font(.system(size: 24, weight: .bold, design: .monospaced))
                    .foregroundColor(.white)
                
                Text("/ \(formattedTime(player.duration))")
                    .font(.system(size: 14, weight: .medium, design: .monospaced))
                    .foregroundColor(SpaceXTheme.textMuted)
            }
            .frame(width: 100, alignment: .leading)
            
            Spacer()
            
            // Play buttons
            HStack(spacing: SpaceXTheme.spacingMD) {
                Button(action: onPlayFull) {
                    VStack(spacing: 4) {
                        Image(systemName: "play.fill")
                            .font(.system(size: 20))
                        Text("Full")
                            .font(.system(size: 10, weight: .medium))
                    }
                    .frame(width: 60, height: 60)
                    .background(SpaceXTheme.surfaceElevated)
                    .foregroundColor(SpaceXTheme.textSecondary)
                    .cornerRadius(12)
                }
                
                Button(action: onPlayTrimmed) {
                    VStack(spacing: 4) {
                        Image(systemName: player.isPlaying ? "pause.fill" : "play.fill")
                            .font(.system(size: 28))
                        Text(player.isPlaying ? "Pause" : "Preview")
                            .font(.system(size: 11, weight: .semibold))
                    }
                    .frame(width: 80, height: 80)
                    .background(
                        player.isPlaying ? SpaceXTheme.accent : SpaceXTheme.accent.opacity(0.2)
                    )
                    .foregroundColor(.white)
                    .cornerRadius(16)
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(SpaceXTheme.accent, lineWidth: 2)
                    )
                    .shadow(color: SpaceXTheme.accentGlow, radius: player.isPlaying ? 12 : 0)
                }
            }
            
            Spacer()
            
            // Stop button
            Button(action: { player.stop() }) {
                Image(systemName: "stop.fill")
                    .font(.system(size: 20))
                    .frame(width: 50, height: 50)
                    .background(SpaceXTheme.surfaceElevated)
                    .foregroundColor(SpaceXTheme.textSecondary)
                    .cornerRadius(12)
            }
        }
        .padding()
        .background(SpaceXTheme.surface)
        .cornerRadius(SpaceXTheme.cornerRadius)
    }
    
    private func formattedTime(_ time: Double) -> String {
        let minutes = Int(time) / 60
        let seconds = Int(time) % 60
        let milliseconds = Int((time.truncatingRemainder(dividingBy: 1)) * 100)
        return String(format: "%d:%02d.%02d", minutes, seconds, milliseconds)
    }
}

#Preview {
    ZStack {
        SpaceXTheme.background.ignoresSafeArea()
        
        VStack(spacing: 20) {
            WaveformTrimView(
                amplitudes: (0..<100).map { _ in Float.random(in: 0.1...1.0) },
                trimStart: 0.2,
                trimEnd: 0.8,
                playheadPosition: 0.5
            )
            .frame(height: 140)
            
            TransportControls(
                player: AudioPlayerManager(),
                onPlayTrimmed: {},
                onPlayFull: {}
            )
        }
        .padding()
    }
}
