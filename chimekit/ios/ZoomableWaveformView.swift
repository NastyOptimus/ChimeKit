import SwiftUI

struct ZoomableWaveformView: View {
    let amplitudes: [Float]
    @Binding var trimStart: Double
    @Binding var trimEnd: Double
    var playheadPosition: Double = 0
    var onTrimChanged: ((Double, Double)) -> Void = { _ in }
    var onPlayheadChanged: ((Double)) -> Void = { _ in }
    
    @State private var scale: CGFloat = 1.0
    @State private var lastScale: CGFloat = 1.0
    @State private var offset: CGFloat = 0
    @State private var lastOffset: CGFloat = 0
    @State private var isDraggingTrimHandle = false
    
    // Visible window (0...1 range)
    private var visibleStart: Double {
        let start = -offset / (totalWidth * scale)
        return max(0, min(1, start))
    }
    
    private var visibleEnd: Double {
        let end = visibleStart + (1.0 / Double(scale))
        return min(1, end)
    }
    
    private let barWidth: CGFloat = 3
    private let barSpacing: CGFloat = 1
    private let totalWidth: CGFloat = 300 // Base width reference
    
    var body: some View {
        GeometryReader { geometry in
            let width = geometry.size.width
            let barCount = Int(width / (barWidth + barSpacing))
            let scaledAmplitudes = resample(amplitudes, to: barCount)
            
            ZStack {
                // Background
                RoundedRectangle(cornerRadius: 8)
                    .fill(Color.white.opacity(0.03))
                
                // Scrollable content
                scrollableWaveform(scaledAmplitudes, in: geometry)
                
                // Fixed trim overlay (always visible)
                trimOverlay(in: geometry.size)
                
                // Fixed trim handles
                trimHandles(in: geometry.size)
                
                // Fixed playhead
                playhead(in: geometry.size)
                
                // Zoom indicator
                if scale > 1.01 {
                    zoomIndicator
                        .position(x: geometry.size.width - 40, y: 20)
                }
            }
        }
    }
    
    private func scrollableWaveform(_ scaledAmplitudes: [Float], in geometry: GeometryProxy) -> some View {
        HStack(spacing: barSpacing) {
            ForEach(0..<scaledAmplitudes.count, id: \.self) { index in
                let globalPosition = Double(index) / Double(scaledAmplitudes.count)
                let isInTrim = globalPosition >= trimStart && globalPosition <= trimEnd
                
                WaveformBarZoomable(
                    amplitude: CGFloat(scaledAmplitudes[index]),
                    isInTrimRange: isInTrim,
                    isInVisibleRange: globalPosition >= visibleStart && globalPosition <= visibleEnd
                )
            }
        }
        .frame(width: geometry.size.width * scale)
        .offset(x: offset)
        .gesture(
            DragGesture()
                .onChanged { value in
                    if !isDraggingTrimHandle {
                        let newOffset = lastOffset + value.translation.width
                        let minOffset = -geometry.size.width * (scale - 1)
                        offset = max(minOffset, min(0, newOffset))
                    }
                }
                .onEnded { _ in
                    lastOffset = offset
                }
        )
        .gesture(
            MagnificationGesture()
                .onChanged { value in
                    scale = max(1.0, min(10.0, lastScale * value))
                }
                .onEnded { _ in
                    lastScale = scale
                    // Reset offset if zoomed out
                    if scale <= 1.01 {
                        withAnimation(.spring()) {
                            offset = 0
                            lastOffset = 0
                        }
                    }
                }
        )
    }
    
    private var zoomIndicator: some View {
        HStack(spacing: 4) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 10))
            Text("\(Int(scale * 100))%")
                .font(.system(size: 10, weight: .medium))
        }
        .foregroundColor(SpaceXTheme.accent)
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(SpaceXTheme.surface)
        .cornerRadius(4)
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
        .allowsHitTesting(false)
    }
    
    private func trimHandles(in size: CGSize) -> some View {
        ZStack {
            trimHandle(at: CGFloat(trimStart), in: size, isStart: true)
                .gesture(
                    DragGesture()
                        .onChanged { value in
                            isDraggingTrimHandle = true
                            let newStart = max(0, min(trimEnd - 0.01, Double(value.location.x / size.width)))
                            onTrimChanged((newStart, trimEnd))
                        }
                        .onEnded { _ in
                            isDraggingTrimHandle = false
                        }
                )
            
            trimHandle(at: CGFloat(trimEnd), in: size, isStart: false)
                .gesture(
                    DragGesture()
                        .onChanged { value in
                            isDraggingTrimHandle = true
                            let newEnd = max(trimStart + 0.01, min(1, Double(value.location.x / size.width)))
                            onTrimChanged((trimStart, newEnd))
                        }
                        .onEnded { _ in
                            isDraggingTrimHandle = false
                        }
                )
        }
    }
    
    private func trimHandle(at position: CGFloat, in size: CGSize, isStart: Bool) -> some View {
        ZStack {
            Rectangle()
                .fill(SpaceXTheme.accent)
                .frame(width: 2, height: size.height)
                .shadow(color: SpaceXTheme.accent, radius: 4)
            
            Circle()
                .fill(SpaceXTheme.accent)
                .frame(width: 24, height: 24)
                .shadow(color: SpaceXTheme.accentGlow, radius: 8)
            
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
        }
        .position(x: CGFloat(playheadPosition) * size.width, y: size.height / 2)
        .allowsHitTesting(false)
    }
    
    private func resample(_ data: [Float], to count: Int) -> [Float] {
        guard data.count > count else { return data }
        var result: [Float] = []
        let step = Double(data.count) / Double(count)
        
        for i in 0..<count {
            let index = Int(Double(i) * step)
            result.append(data[min(index, data.count - 1)])
        }
        
        return result
    }
}

struct WaveformBarZoomable: View {
    let amplitude: CGFloat
    let isInTrimRange: Bool
    let isInVisibleRange: Bool
    
    var body: some View {
        RoundedRectangle(cornerRadius: 1.5)
            .fill(isInTrimRange && isInVisibleRange ? gradient : Color.white.opacity(0.1))
            .frame(width: 3)
            .frame(height: max(4, amplitude * 90))
            .opacity(isInVisibleRange ? 1 : 0.3)
    }
    
    private var gradient: LinearGradient {
        LinearGradient(
            colors: [SpaceXTheme.accent, SpaceXTheme.accent.opacity(0.7)],
            startPoint: .top,
            endPoint: .bottom
        )
    }
}

#Preview {
    ZoomableWaveformView(
        amplitudes: (0..<200).map { _ in Float.random(in: 0.1...1.0) },
        trimStart: .constant(0.2),
        trimEnd: .constant(0.8)
    )
    .frame(height: 140)
    .padding()
}
