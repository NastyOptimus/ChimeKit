import SwiftUI
import AVFoundation

// MARK: - Theme

struct SpaceXTheme {
    static let background = Color.black
    static let surface = Color(hex: 0x1a1a1a)
    static let surfaceLight = Color(hex: 0x2a2a2a)
    static let accent = Color(hex: 0x005288) // SpaceX blue
    static let accentGlow = Color(hex: 0x00a8e8)
    static let success = Color(hex: 0x00c853)
    static let warning = Color(hex: 0xffab00)
    static let danger = Color(hex: 0xff3d00)
    static let textPrimary = Color.white
    static let textSecondary = Color.gray
    
    static let spacingSM: CGFloat = 8
    static let spacingMD: CGFloat = 16
    static let spacingLG: CGFloat = 24
    static let spacingXL: CGFloat = 32
    
    static let radius: CGFloat = 12
    static let radiusSM: CGFloat = 8
}

extension Color {
    init(hex: UInt) {
        self.init(
            red: Double((hex >> 16) & 0xFF) / 255.0,
            green: Double((hex >> 8) & 0xFF) / 255.0,
            blue: Double(hex & 0xFF) / 255.0
        )
    }
}

// MARK: - Model

class ChimeKitModel: ObservableObject {
    @Published var audioURL: URL?
    @Published var isProcessing = false
    @Published var startTime: Double = 0
    @Published var endTime: Double = 10
    @Published var duration: Double = 10
    @Published var selectedPreset: LoudnessPreset = .loud
    @Published var filename: String = "lock_sound"
    @Published var soundType: SoundType = .lock
    @Published var showSuccess = false
    @Published var exportURL: URL?
    
    enum SoundType: String, CaseIterable {
        case lock = "Lock Sound"
        case horn = "Horn"
        
        var icon: String {
            switch self {
            case .lock: return "lock.fill"
            case .horn: return "speaker.wave.3.fill"
            }
        }
        
        var maxDuration: Double {
            switch self {
            case .lock: return 5.0
            case .horn: return 10.0
            }
        }
    }
    
    var isTeslaSafeName: Bool {
        let allowed = CharacterSet.alphanumerics.union(CharacterSet(charactersIn: "._-"))
        return filename.unicodeScalars.allSatisfy { allowed.contains($0) }
    }
    
    func fixFilename() {
        var fixed = filename
            .replacingOccurrences(of: " ", with: "_")
            .replacingOccurrences(of: "-", with: "_")
        
        let allowed = CharacterSet.alphanumerics.union(CharacterSet(charactersIn: "._"))
        fixed = String(fixed.unicodeScalars.filter { allowed.contains($0) })
        
        if !fixed.hasPrefix("01_") {
            fixed = "01_" + fixed
        }
        
        filename = fixed
    }
    
    func loadAudio(url: URL) {
        audioURL = url
        
        // Get audio duration
        let asset = AVAsset(url: url)
        let duration = asset.duration
        self.duration = CMTimeGetSeconds(duration)
        self.endTime = min(self.duration, 5.0)
        self.startTime = 0
        
        // Set default filename from URL
        filename = url.deletingPathExtension().lastPathComponent
    }
}

enum LoudnessPreset: String, CaseIterable {
    case loud = "Loud"
    case louder = "Louder"
    case loudest = "Loudest"
    
    var gain: Float {
        switch self {
        case .loud: return 1.5
        case .louder: return 2.0
        case .loudest: return 3.0
        }
    }
    
    var description: String {
        switch self {
        case .loud: return "Good for most cars"
        case .louder: return "Better for busy areas"
        case .loudest: return "Maximum volume"
        }
    }
}

// MARK: - Main View

struct ContentView: View {
    @StateObject private var model = ChimeKitModel()
    @State private var showingFilePicker = false
    @State private var dragOver = false
    
    var body: some View {
        HStack(spacing: 0) {
            // Sidebar
            SidebarView(model: model, showingFilePicker: $showingFilePicker)
                .frame(width: 280)
                .background(SpaceXTheme.surface)
            
            // Main content
            ZStack {
                SpaceXTheme.background.ignoresSafeArea()
                
                if model.audioURL == nil {
                    DropZoneView(model: model, dragOver: $dragOver, showingFilePicker: $showingFilePicker)
                } else {
                    EditorView(model: model)
                }
            }
        }
        .fileImporter(
            isPresented: $showingFilePicker,
            allowedContentTypes: [.audio],
            allowsMultipleSelection: false
        ) { result in
            switch result {
            case .success(let urls):
                if let url = urls.first {
                    model.loadAudio(url: url)
                }
            case .failure(let error):
                print("Import error: \(error)")
            }
        }
    }
}

// MARK: - Sidebar

struct SidebarView: View {
    @ObservedObject var model: ChimeKitModel
    @Binding var showingFilePicker: Bool
    
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Header
            VStack(alignment: .leading, spacing: SpaceXTheme.spacingSM) {
                HStack {
                    Image(systemName: "sparkles")
                        .font(.title2)
                        .foregroundStyle(SpaceXTheme.accentGlow)
                    Text("ChimeKit")
                        .font(.title2.bold())
                        .foregroundStyle(.white)
                }
                
                Text("Tesla Lock Sound Creator")
                    .font(.caption)
                    .foregroundStyle(SpaceXTheme.textSecondary)
            }
            .padding()
            .background(SpaceXTheme.background)
            
            Divider()
            
            ScrollView {
                VStack(alignment: .leading, spacing: SpaceXTheme.spacingMD) {
                    // Import Button
                    Button {
                        showingFilePicker = true
                    } label: {
                        HStack {
                            Image(systemName: "plus.circle.fill")
                            Text("Import Audio")
                        }
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding()
                        .background(SpaceXTheme.accent)
                        .cornerRadius(SpaceXTheme.radiusSM)
                    }
                    .buttonStyle(.plain)
                    
                    if model.audioURL != nil {
                        // Sound Type
                        VStack(alignment: .leading, spacing: SpaceXTheme.spacingSM) {
                            Text("SOUND TYPE")
                                .font(.caption2.bold())
                                .foregroundStyle(SpaceXTheme.textSecondary)
                            
                            Picker("", selection: $model.soundType) {
                                ForEach(ChimeKitModel.SoundType.allCases, id: \.self) { type in
                                    HStack {
                                        Image(systemName: type.icon)
                                        Text(type.rawValue)
                                    }
                                    .tag(type)
                                }
                            }
                            .pickerStyle(.segmented)
                        }
                        
                        // Loudness Preset
                        VStack(alignment: .leading, spacing: SpaceXTheme.spacingSM) {
                            Text("LOUDNESS")
                                .font(.caption2.bold())
                                .foregroundStyle(SpaceXTheme.textSecondary)
                            
                            VStack(spacing: 8) {
                                ForEach(LoudnessPreset.allCases, id: \.self) { preset in
                                    PresetButton(preset: preset, isSelected: model.selectedPreset == preset) {
                                        model.selectedPreset = preset
                                    }
                                }
                            }
                        }
                        
                        // Filename
                        VStack(alignment: .leading, spacing: SpaceXTheme.spacingSM) {
                            HStack {
                                Text("FILENAME")
                                    .font(.caption2.bold())
                                    .foregroundStyle(SpaceXTheme.textSecondary)
                                
                                Spacer()
                                
                                if !model.isTeslaSafeName {
                                    Image(systemName: "exclamationmark.triangle.fill")
                                        .foregroundStyle(SpaceXTheme.warning)
                                        .font(.caption)
                                }
                            }
                            
                            TextField("", text: $model.filename)
                                .textFieldStyle(.plain)
                                .padding(8)
                                .background(SpaceXTheme.surfaceLight)
                                .cornerRadius(SpaceXTheme.radiusSM)
                                .foregroundStyle(model.isTeslaSafeName ? .white : SpaceXTheme.warning)
                            
                            if !model.isTeslaSafeName {
                                Button("Fix Name") {
                                    model.fixFilename()
                                }
                                .font(.caption)
                                .foregroundStyle(SpaceXTheme.accentGlow)
                                .buttonStyle(.plain)
                            }
                        }
                        
                        Divider()
                            .background(SpaceXTheme.surfaceLight)
                        
                        // Export Button
                        ExportButton(model: model)
                    }
                    
                    Spacer(minLength: SpaceXTheme.spacingLG)
                    
                    // Instructions
                    VStack(alignment: .leading, spacing: SpaceXTheme.spacingSM) {
                        Text("HOW TO USE")
                            .font(.caption2.bold())
                            .foregroundStyle(SpaceXTheme.textSecondary)
                        
                        InstructionStep(number: 1, text: "Import an audio file")
                        InstructionStep(number: 2, text: "Trim to 1-5 seconds")
                        InstructionStep(number: 3, text: "Choose loudness preset")
                        InstructionStep(number: 4, text: "Export to USB drive")
                        InstructionStep(number: 5, text: "In Tesla: Toybox → Boombox → Lock Sound")
                    }
                }
                .padding()
            }
            
            Spacer()
        }
        .background(SpaceXTheme.surface)
    }
}

struct PresetButton: View {
    let preset: LoudnessPreset
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(preset.rawValue)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(isSelected ? .white : SpaceXTheme.textPrimary)
                    
                    Text(preset.description)
                        .font(.caption2)
                        .foregroundStyle(isSelected ? .white.opacity(0.8) : SpaceXTheme.textSecondary)
                }
                
                Spacer()
                
                if isSelected {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(.white)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(isSelected ? SpaceXTheme.accent : SpaceXTheme.surfaceLight)
            .cornerRadius(SpaceXTheme.radiusSM)
        }
        .buttonStyle(.plain)
    }
}

struct InstructionStep: View {
    let number: Int
    let text: String
    
    var body: some View {
        HStack(spacing: SpaceXTheme.spacingSM) {
            Text("\(number)")
                .font(.caption.bold())
                .foregroundStyle(SpaceXTheme.accentGlow)
                .frame(width: 20, height: 20)
                .background(SpaceXTheme.accent.opacity(0.3))
                .cornerRadius(4)
            
            Text(text)
                .font(.caption)
                .foregroundStyle(SpaceXTheme.textSecondary)
                
            Spacer()
        }
    }
}

// MARK: - Drop Zone

struct DropZoneView: View {
    @ObservedObject var model: ChimeKitModel
    @Binding var dragOver: Bool
    @Binding var showingFilePicker: Bool
    
    var body: some View {
        VStack(spacing: SpaceXTheme.spacingLG) {
            Spacer()
            
            ZStack {
                RoundedRectangle(cornerRadius: SpaceXTheme.radius)
                    .strokeBorder(
                        dragOver ? SpaceXTheme.accentGlow : SpaceXTheme.surfaceLight,
                        style: StrokeStyle(lineWidth: 2, dash: [10, 5])
                    )
                    .background(
                        RoundedRectangle(cornerRadius: SpaceXTheme.radius)
                            .fill(dragOver ? SpaceXTheme.accent.opacity(0.1) : SpaceXTheme.surface.opacity(0.5))
                    )
                    .frame(width: 400, height: 250)
                
                VStack(spacing: SpaceXTheme.spacingMD) {
                    Image(systemName: "waveform")
                        .font(.system(size: 60))
                        .foregroundStyle(SpaceXTheme.accentGlow)
                    
                    Text("Drop audio file here")
                        .font(.title3.bold())
                        .foregroundStyle(.white)
                    
                    Text("or click to browse")
                        .font(.subheadline)
                        .foregroundStyle(SpaceXTheme.textSecondary)
                    
                    Text("Supports: MP3, WAV, M4A, AAC")
                        .font(.caption)
                        .foregroundStyle(SpaceXTheme.textSecondary.opacity(0.7))
                }
            }
            .onTapGesture {
                showingFilePicker = true
            }
            .onDrop(of: [.fileURL], isTargeted: $dragOver) { providers in
                guard let provider = providers.first else { return false }
                
                _ = provider.loadObject(ofClass: URL.self) { url, _ in
                    if let url = url {
                        DispatchQueue.main.async {
                            model.loadAudio(url: url)
                        }
                    }
                }
                return true
            }
            
            Spacer()
            
            // Example presets
            VStack(spacing: SpaceXTheme.spacingMD) {
                Text("QUICK START")
                    .font(.caption2.bold())
                    .foregroundStyle(SpaceXTheme.textSecondary)
                
                HStack(spacing: SpaceXTheme.spacingMD) {
                    QuickStartCard(icon: "lock.fill", title: "Classic Lock", description: "Short 'beep' sound")
                    QuickStartCard(icon: "star.fill", title: "Star Trek", description: "Sci-fi door chime")
                    QuickStartCard(icon: "gamecontroller.fill", title: "Mario Coin", description: "Retro game sound")
                }
            }
            .padding(.bottom, SpaceXTheme.spacingXL)
        }
    }
}

struct QuickStartCard: View {
    let icon: String
    let title: String
    let description: String
    
    var body: some View {
        VStack(spacing: SpaceXTheme.spacingSM) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundStyle(SpaceXTheme.accentGlow)
            
            Text(title)
                .font(.subheadline.bold())
                .foregroundStyle(.white)
            
            Text(description)
                .font(.caption)
                .foregroundStyle(SpaceXTheme.textSecondary)
                .multilineTextAlignment(.center)
        }
        .frame(width: 120)
        .padding()
        .background(SpaceXTheme.surface)
        .cornerRadius(SpaceXTheme.radius)
        .overlay(
            RoundedRectangle(cornerRadius: SpaceXTheme.radius)
                .stroke(SpaceXTheme.surfaceLight, lineWidth: 1)
        )
    }
}

// MARK: - Editor View

struct EditorView: View {
    @ObservedObject var model: ChimeKitModel
    @StateObject private var player = AudioPlayerManager()
    
    var body: some View {
        VStack(spacing: SpaceXTheme.spacingLG) {
            // File info header
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(model.audioURL?.lastPathComponent ?? "Unknown")
                        .font(.headline)
                        .foregroundStyle(.white)
                    
                    Text(String(format: "Duration: %.2fs", model.duration))
                        .font(.caption)
                        .foregroundStyle(SpaceXTheme.textSecondary)
                }
                
                Spacer()
                
                HStack(spacing: SpaceXTheme.spacingSM) {
                    Label(model.soundType.rawValue, systemImage: model.soundType.icon)
                        .font(.caption)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(SpaceXTheme.accent.opacity(0.3))
                        .foregroundStyle(SpaceXTheme.accentGlow)
                        .cornerRadius(4)
                    
                    Label(model.selectedPreset.rawValue, systemImage: "speaker.wave.2.fill")
                        .font(.caption)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(SpaceXTheme.success.opacity(0.3))
                        .foregroundStyle(SpaceXTheme.success)
                        .cornerRadius(4)
                }
            }
            .padding()
            .background(SpaceXTheme.surface)
            .cornerRadius(SpaceXTheme.radius)
            
            // Waveform visualization
            WaveformView(duration: model.duration, startTime: $model.startTime, endTime: $model.endTime)
                .frame(height: 200)
                .background(SpaceXTheme.surface)
                .cornerRadius(SpaceXTheme.radius)
            
            // Trim controls
            VStack(spacing: SpaceXTheme.spacingMD) {
                HStack {
                    Text("TRIM")
                        .font(.caption2.bold())
                        .foregroundStyle(SpaceXTheme.textSecondary)
                    
                    Spacer()
                    
                    Text(String(format: "Selected: %.2fs - %.2fs (%.2fs)", model.startTime, model.endTime, model.endTime - model.startTime))
                        .font(.caption)
                        .foregroundStyle(SpaceXTheme.textSecondary)
                }
                
                HStack(spacing: SpaceXTheme.spacingMD) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Start")
                            .font(.caption2)
                            .foregroundStyle(SpaceXTheme.textSecondary)
                        Text(String(format: "%.2fs", model.startTime))
                            .font(.system(.body, design: .monospaced))
                            .foregroundStyle(.white)
                    }
                    
                    Slider(value: $model.startTime, in: 0...max(0, model.endTime - 0.1))
                        .tint(SpaceXTheme.accent)
                    
                    Button {
                        model.startTime = 0
                    } label: {
                        Image(systemName: "arrow.counterclockwise")
                            .foregroundStyle(SpaceXTheme.textSecondary)
                    }
                    .buttonStyle(.plain)
                }
                
                HStack(spacing: SpaceXTheme.spacingMD) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("End")
                            .font(.caption2)
                            .foregroundStyle(SpaceXTheme.textSecondary)
                        Text(String(format: "%.2fs", model.endTime))
                            .font(.system(.body, design: .monospaced))
                            .foregroundStyle(.white)
                    }
                    
                    Slider(value: $model.endTime, in: min(model.duration, model.startTime + 0.1)...model.duration)
                        .tint(SpaceXTheme.accent)
                    
                    Button {
                        let maxDuration = model.soundType.maxDuration
                        model.endTime = min(model.startTime + maxDuration, model.duration)
                    } label: {
                        Image(systemName: "scissors")
                            .foregroundStyle(SpaceXTheme.textSecondary)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding()
            .background(SpaceXTheme.surface)
            .cornerRadius(SpaceXTheme.radius)
            
            // Playback controls
            HStack(spacing: SpaceXTheme.spacingLG) {
                Button {
                    if player.isPlaying {
                        player.stop()
                    } else if let url = model.audioURL {
                        player.play(url: url, startTime: model.startTime, endTime: model.endTime)
                    }
                } label: {
                    HStack {
                        Image(systemName: player.isPlaying ? "stop.fill" : "play.fill")
                        Text(player.isPlaying ? "Stop" : "Preview")
                    }
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 12)
                    .background(player.isPlaying ? SpaceXTheme.danger : SpaceXTheme.accent)
                    .cornerRadius(SpaceXTheme.radiusSM)
                }
                .buttonStyle(.plain)
                
                Spacer()
                
                // Quick trim presets
                HStack(spacing: SpaceXTheme.spacingSM) {
                    Button {
                        model.endTime = min(model.startTime + 1.0, model.duration)
                    } label: {
                        Text("1s")
                            .font(.caption)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(SpaceXTheme.surfaceLight)
                            .foregroundStyle(SpaceXTheme.textSecondary)
                            .cornerRadius(SpaceXTheme.radiusSM)
                    }
                    .buttonStyle(.plain)
                    
                    Button {
                        model.endTime = min(model.startTime + 2.0, model.duration)
                    } label: {
                        Text("2s")
                            .font(.caption)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(SpaceXTheme.surfaceLight)
                            .foregroundStyle(SpaceXTheme.textSecondary)
                            .cornerRadius(SpaceXTheme.radiusSM)
                    }
                    .buttonStyle(.plain)
                    
                    Button {
                        model.endTime = min(model.startTime + 5.0, model.duration)
                    } label: {
                        Text("5s")
                            .font(.caption)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(SpaceXTheme.surfaceLight)
                            .foregroundStyle(SpaceXTheme.textSecondary)
                            .cornerRadius(SpaceXTheme.radiusSM)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding()
            .background(SpaceXTheme.surface)
            .cornerRadius(SpaceXTheme.radius)
            
            Spacer()
        }
        .padding()
    }
}

// MARK: - Waveform View

struct WaveformView: View {
    let duration: Double
    @Binding var startTime: Double
    @Binding var endTime: Double
    
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                // Background
                SpaceXTheme.surface
                
                // Simulated waveform
                Canvas { context, size in
                    let barWidth: CGFloat = 3
                    let gap: CGFloat = 2
                    let totalBars = Int(size.width / (barWidth + gap))
                    
                    for i in 0..<totalBars {
                        let x = CGFloat(i) * (barWidth + gap)
                        let progress = Double(i) / Double(totalBars)
                        
                        // Generate pseudo-random height based on position
                        let randomFactor = sin(Double(i) * 0.5) * 0.5 + 0.5
                        let height = CGFloat(randomFactor) * size.height * 0.8 + size.height * 0.1
                        
                        let y = (size.height - height) / 2
                        let barRect = CGRect(x: x, y: y, width: barWidth, height: height)
                        
                        // Check if this bar is in the selected region
                        let barTime = progress * duration
                        let isSelected = barTime >= startTime && barTime <= endTime
                        
                        let color = isSelected ? SpaceXTheme.accentGlow : SpaceXTheme.surfaceLight
                        context.fill(Path(barRect), with: .color(color))
                    }
                }
                
                // Selection overlay
                let startX = CGFloat(startTime / duration) * geometry.size.width
                let endX = CGFloat(endTime / duration) * geometry.size.width
                
                // Start handle
                Rectangle()
                    .fill(SpaceXTheme.accent)
                    .frame(width: 4)
                    .position(x: startX, y: geometry.size.height / 2)
                    .gesture(
                        DragGesture()
                            .onChanged { value in
                                let newTime = Double(value.location.x / geometry.size.width) * duration
                                startTime = max(0, min(newTime, endTime - 0.1))
                            }
                    )
                
                // End handle
                Rectangle()
                    .fill(SpaceXTheme.accent)
                    .frame(width: 4)
                    .position(x: endX, y: geometry.size.height / 2)
                    .gesture(
                        DragGesture()
                            .onChanged { value in
                                let newTime = Double(value.location.x / geometry.size.width) * duration
                                endTime = min(duration, max(newTime, startTime + 0.1))
                            }
                    )
                
                // Selection region highlight
                Rectangle()
                    .fill(SpaceXTheme.accent.opacity(0.1))
                    .frame(width: endX - startX)
                    .position(x: (startX + endX) / 2, y: geometry.size.height / 2)
            }
        }
    }
}

// MARK: - Export Button

struct ExportButton: View {
    @ObservedObject var model: ChimeKitModel
    @State private var showingSavePanel = false
    @State private var isExporting = false
    
    var body: some View {
        Button {
            showingSavePanel = true
        } label: {
            HStack {
                Image(systemName: "square.and.arrow.up")
                if isExporting {
                    ProgressView()
                        .scaleEffect(0.8)
                        .tint(.white)
                } else {
                    Text("Export to USB")
                }
            }
            .font(.system(size: 14, weight: .semibold))
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding()
            .background(SpaceXTheme.success)
            .cornerRadius(SpaceXTheme.radiusSM)
        }
        .buttonStyle(.plain)
        .disabled(isExporting)
        .sheet(isPresented: $showingSavePanel) {
            SavePanelView(model: model, isExporting: $isExporting)
        }
    }
}

struct SavePanelView: View {
    @ObservedObject var model: ChimeKitModel
    @Binding var isExporting: Bool
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        VStack(spacing: SpaceXTheme.spacingLG) {
            Text("Export Tesla Lock Sound")
                .font(.title2.bold())
            
            VStack(alignment: .leading, spacing: SpaceXTheme.spacingMD) {
                Text("INSTRUCTIONS")
                    .font(.caption2.bold())
                    .foregroundStyle(SpaceXTheme.textSecondary)
                
                VStack(alignment: .leading, spacing: SpaceXTheme.spacingSM) {
                    InstructionRow(number: 1, text: "Insert your Tesla USB drive")
                    InstructionRow(number: 2, text: "Create a folder named 'Boombox' at the root")
                    InstructionRow(number: 3, text: "Save your sound file there")
                    InstructionRow(number: 4, text: "In your Tesla: Toybox → Boombox → Lock Sound")
                }
            }
            .padding()
            .background(SpaceXTheme.surface)
            .cornerRadius(SpaceXTheme.radius)
            
            VStack(alignment: .leading, spacing: SpaceXTheme.spacingSM) {
                Text("FILENAME")
                    .font(.caption2.bold())
                    .foregroundStyle(SpaceXTheme.textSecondary)
                
                Text("\(model.filename).wav")
                    .font(.system(.body, design: .monospaced))
                    .padding()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(SpaceXTheme.surfaceLight)
                    .cornerRadius(SpaceXTheme.radiusSM)
                    .foregroundStyle(.white)
                
                if !model.isTeslaSafeName {
                    HStack {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .foregroundStyle(SpaceXTheme.warning)
                        Text("Filename contains invalid characters for Tesla")
                            .font(.caption)
                            .foregroundStyle(SpaceXTheme.warning)
                    }
                }
            }
            
            HStack(spacing: SpaceXTheme.spacingMD) {
                Button("Cancel") {
                    dismiss()
                }
                .buttonStyle(.bordered)
                
                Button("Choose Save Location") {
                    exportFile()
                }
                .buttonStyle(.borderedProminent)
                .tint(Color(NSColor.systemGreen))
                .disabled(!model.isTeslaSafeName)
            }
            
            Spacer()
        }
        .padding()
        .frame(width: 500, height: 400)
        .background(SpaceXTheme.background)
    }
    
    func exportFile() {
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "\(model.filename).wav"
        panel.allowedContentTypes = [.wav]
        
        if panel.runModal() == .OK {
            isExporting = true
            
            // Simulate export processing
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                isExporting = false
                dismiss()
                model.showSuccess = true
                
                // Create a dummy exported file for demo purposes
                if let url = panel.url {
                    let dummyContent = "Tesla Lock Sound - \(model.filename)\nTrim: \(model.startTime)s - \(model.endTime)s\nLoudness: \(model.selectedPreset.rawValue)"
                    try? dummyContent.write(to: url, atomically: true, encoding: .utf8)
                    model.exportURL = url
                }
            }
        }
    }
}

struct InstructionRow: View {
    let number: Int
    let text: String
    
    var body: some View {
        HStack(spacing: SpaceXTheme.spacingSM) {
            Text("\(number)")
                .font(.caption.bold())
                .foregroundStyle(SpaceXTheme.accentGlow)
                .frame(width: 24, height: 24)
                .background(SpaceXTheme.accent.opacity(0.3))
                .cornerRadius(12)
            
            Text(text)
                .font(.subheadline)
                .foregroundStyle(.white)
                
            Spacer()
        }
    }
}

// MARK: - Audio Player Manager

class AudioPlayerManager: ObservableObject {
    @Published var isPlaying = false
    private var player: AVAudioPlayer?
    private var timer: Timer?
    
    func play(url: URL, startTime: Double, endTime: Double) {
        do {
            player = try AVAudioPlayer(contentsOf: url)
            player?.currentTime = startTime
            player?.play()
            isPlaying = true
            
            // Stop at end time
            let duration = endTime - startTime
            timer?.invalidate()
            timer = Timer.scheduledTimer(withTimeInterval: duration, repeats: false) { _ in
                self.stop()
            }
        } catch {
            print("Error playing audio: \(error)")
        }
    }
    
    func stop() {
        player?.stop()
        isPlaying = false
        timer?.invalidate()
        timer = nil
    }
}

// MARK: - Content Preview

#Preview {
    ContentView()
        .frame(width: 1000, height: 700)
}
