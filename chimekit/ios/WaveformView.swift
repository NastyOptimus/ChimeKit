import SwiftUI

struct WaveformView: View {
    let amplitudes: [Float]
    var trimStart: Double = 0
    var trimEnd: Double = 1
    var onTrimChanged: ((Double, Double)) -> Void = { _ in }
    
    @State private var dragStartX: CGFloat?
    @State private var isDraggingStart = false
    @State private var isDraggingEnd = false
    
    private let barWidth: CGFloat = 3
    private let barSpacing: CGFloat = 1
    
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                // Background track
                RoundedRectangle(cornerRadius: 4)
                    .fill(Color.white.opacity(0.05))
                
                // Waveform bars
                HStack(spacing: barSpacing) {
                    ForEach(0..<amplitudes.count, id: \.self) { index in
                        WaveformBar(
                            amplitude: CGFloat(amplitudes[index]),
                            isInTrimRange: isInTrimRange(index: index, total: amplitudes.count)
                        )
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .padding(.horizontal, 4)
                
                // Trim overlay (darken outside trim range)
                trimOverlay(in: geometry.size)
                
                // Trim handles
                trimHandles(in: geometry.size)
            }
        }
    }
    
    private func isInTrimRange(index: Int, total: Int) -> Bool {
        let position = Double(index) / Double(total)
        return position >= trimStart && position <= trimEnd
    }
    
    private func trimOverlay(in size: CGSize) -> some View {
        HStack(spacing: 0) {
            // Before trim start
            Rectangle()
                .fill(Color.black.opacity(0.6))
                .frame(width: CGFloat(trimStart) * size.width)
            
            // Trimmed area (transparent)
            Rectangle()
                .fill(Color.clear)
                .frame(width: CGFloat(trimEnd - trimStart) * size.width)
            
            // After trim end
            Rectangle()
                .fill(Color.black.opacity(0.6))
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
                            let newStart = max(0, min(trimEnd - 0.1, Double(value.location.x / size.width)))
                            onTrimChanged((newStart, trimEnd))
                        }
                )
            
            // End handle
            trimHandle(at: CGFloat(trimEnd), in: size, isStart: false)
                .gesture(
                    DragGesture()
                        .onChanged { value in
                            let newEnd = max(trimStart + 0.1, min(1, Double(value.location.x / size.width)))
                            onTrimChanged((trimStart, newEnd))
                        }
                )
        }
    }
    
    private func trimHandle(at position: CGFloat, in size: CGSize, isStart: Bool) -> some View {
        ZStack {
            // Vertical line
            Rectangle()
                .fill(SpaceXTheme.accent)
                .frame(width: 2, height: size.height)
            
            // Handle knob
            Circle()
                .fill(SpaceXTheme.accent)
                .frame(width: 20, height: 20)
                .shadow(color: SpaceXTheme.accentGlow, radius: 10)
            
            // Handle icon
            Image(systemName: isStart ? "chevron.left" : "chevron.right")
                .font(.system(size: 10, weight: .bold))
                .foregroundColor(.white)
        }
        .position(x: position * size.width, y: size.height / 2)
    }
}

struct WaveformBar: View {
    let amplitude: CGFloat
    let isInTrimRange: Bool
    
    var body: some View {
        RoundedRectangle(cornerRadius: 1.5)
            .fill(isInTrimRange ? SpaceXTheme.accent : Color.white.opacity(0.2))
            .frame(width: 3)
            .frame(height: max(4, amplitude * 80))
    }
}

// Preview helper
struct WaveformPreview: View {
    @State private var trimStart: Double = 0.2
    @State private var trimEnd: Double = 0.8
    
    var body: some View {
        ZStack {
            SpaceXTheme.background.ignoresSafeArea()
            
            VStack(spacing: 40) {
                Text("Waveform Trim")
                    .font(SpaceXTheme.fontHeadline)
                    .foregroundColor(.white)
                
                WaveformView(
                    amplitudes: generatePreviewAmplitudes(),
                    trimStart: trimStart,
                    trimEnd: trimEnd,
                    onTrimChanged: { start, end in
                        trimStart = start
                        trimEnd = end
                    }
                )
                .frame(height: 120)
                .spacexCard()
                
                VStack(spacing: 8) {
                    Text("Trim: \(String(format: "%.2f", trimStart))s - \(String(format: "%.2f", trimEnd))s")
                        .font(SpaceXTheme.fontCaption)
                        .foregroundColor(SpaceXTheme.textSecondary)
                    
                    Text("Duration: \(String(format: "%.2f", (trimEnd - trimStart) * 5))s")
                        .font(SpaceXTheme.fontCaption)
                        .foregroundColor(SpaceXTheme.accent)
                }
                
                Spacer()
            }
            .padding()
        }
    }
    
    private func generatePreviewAmplitudes() -> [Float] {
        var amplitudes: [Float] = []
        for i in 0..<100 {
            let t = Double(i) / 100.0
            let wave1 = sin(t * 10 * .pi) * 0.5 + 0.5
            let wave2 = sin(t * 25 * .pi) * 0.3 + 0.3
            let noise = Float.random(in: 0.1...0.3)
            amplitudes.append(Float(wave1 * 0.6 + wave2 * 0.3 + noise * 0.1))
        }
        return amplitudes
    }
}

#Preview {
    WaveformPreview()
}
