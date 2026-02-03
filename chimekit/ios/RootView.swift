import SwiftUI

struct RootView: View {
    @StateObject private var model = ChimeKitModel()
    @StateObject private var player = AudioPlayerManager()
    
    @State private var showingImporter = false
    @State private var showingUSBWizard = false
    @State private var showingPresetSelector = false
    @State private var showingQRShare = false
    @State private var isExporting = false
    @State private var showSuccess = false
    
    var body: some View {
        NavigationView {
            ZStack {
                SpaceXTheme.background.ignoresSafeArea()
                
                VStack(spacing: 0) {
                    // Progress indicator at top
                    if model.audioURL != nil {
                        ProgressIndicator(currentStep: currentStep, totalSteps: 4)
                            .padding(.horizontal)
                            .padding(.top, 8)
                    }
                    
                    ScrollView {
                        VStack(spacing: SpaceXTheme.spacingLG) {
                            if model.audioURL == nil {
                                WelcomeView(
                                    onImport: { showingImporter = true },
                                    onPreset: { showingPresetSelector = true }
                                )
                            } else {
                                EditorView(model: model, player: player)
                            }
                        }
                        .padding()
                    }
                    
                    // Bottom action bar
                    if model.audioURL != nil {
                        ActionBar(
                            model: model,
                            isExporting: $isExporting,
                            showingQRShare: $showingQRShare,
                            onExport: { showingUSBWizard = true },
                            onReimport: { 
                                player.stop()
                                showingImporter = true 
                            }
                        )
                        .padding()
                        .background(
                            SpaceXTheme.surface
                                .overlay(
                                    Rectangle()
                                        .fill(Color.white.opacity(0.05))
                                        .frame(height: 1)
                                        .frame(maxHeight: .infinity, alignment: .top)
                                )
                        )
                    }
                }
            }
            .navigationTitle("ChimeKit")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    if model.audioURL != nil {
                        Button {
                            showingImporter = true
                        } label: {
                            Image(systemName: "arrow.triangle.2.circlepath")
                                .font(.system(size: 16, weight: .semibold))
                        }
                    }
                }
            }
            .sheet(isPresented: $showingImporter) {
                DocumentPickerSheet(model: model, player: player)
            }
            .sheet(isPresented: $showingUSBWizard) {
                USBWizardFlow(isPresented: $showingUSBWizard, model: model, player: player)
            }
            .sheet(isPresented: $showingPresetSelector) {
                PresetSelectorView(model: model, isPresented: $showingPresetSelector)
            }
            .sheet(isPresented: $showingQRShare) {
                if let url = model.audioURL {
                    QRShareSheet(audioURL: url, filename: model.filename, isPresented: $showingQRShare)
                }
            }
            .overlay {
                if showSuccess {
                    SuccessOverlay()
                        .transition(.opacity.combined(with: .scale))
                        .onAppear {
                            DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                                withAnimation {
                                    showSuccess = false
                                }
                            }
                        }
                }
            }
        }
        .onChange(of: model.audioURL) { _ in
            if let url = model.audioURL {
                Task {
                    try? await player.load(url: url)
                }
            }
        }
    }
    
    private var currentStep: Int {
        if model.filename.isEmpty || !model.filename.isValidTeslaFilename { return 1 }
        if model.trimStart == 0 && model.trimEnd == 1 { return 2 }
        if model.loudness == .loud { return 3 }
        return 4
    }
}

// MARK: - Welcome View

struct WelcomeView: View {
    let onImport: () -> Void
    let onPreset: () -> Void
    
    var body: some View {
        VStack(spacing: SpaceXTheme.spacingXL) {
            Spacer()
            
            VStack(spacing: SpaceXTheme.spacingLG) {
                // Animated waveform icon
                WaveformIcon()
                    .frame(width: 120, height: 120)
                
                VStack(spacing: SpaceXTheme.spacingSM) {
                    Text("Create Tesla Lock Sounds")
                        .font(SpaceXTheme.fontHeadline)
                        .foregroundColor(.white)
                    
                    Text("Import any audio. Trim it. Export to USB.")
                        .font(SpaceXTheme.fontBody)
                        .foregroundColor(SpaceXTheme.textSecondary)
                        .multilineTextAlignment(.center)
                }
            }
            
            Spacer()
            
            VStack(spacing: SpaceXTheme.spacingSM) {
                SpaceXPrimaryButton(
                    title: "Import Audio",
                    icon: "waveform",
                    action: onImport
                )
                
                SpaceXSecondaryButton(
                    title: "Choose Starter Sound",
                    icon: "wand.and.stars",
                    action: onPreset
                )
                
                Text("Supports MP3, WAV, M4A, AAC")
                    .font(SpaceXTheme.fontCaption)
                    .foregroundColor(SpaceXTheme.textMuted)
            }
        }
        .padding(.vertical, SpaceXTheme.spacingXL)
    }
}

struct WaveformIcon: View {
    @State private var animating = false
    
    var body: some View {
        ZStack {
            Circle()
                .fill(SpaceXTheme.accent.opacity(0.1))
                .frame(width: 120, height: 120)
            
            Circle()
                .stroke(SpaceXTheme.accent.opacity(0.3), lineWidth: 2)
                .frame(width: 120, height: 120)
            
            Image(systemName: "waveform")
                .font(.system(size: 50))
                .foregroundColor(SpaceXTheme.accent)
                .symbolEffect(.pulse, options: .repeating, value: animating)
        }
        .onAppear { animating = true }
    }
}

// MARK: - Progress Indicator

struct ProgressIndicator: View {
    let currentStep: Int
    let totalSteps: Int
    
    let labels = ["Import", "Trim", "Enhance", "Export"]
    
    var body: some View {
        VStack(spacing: SpaceXTheme.spacingXS) {
            HStack(spacing: 0) {
                ForEach(0..<totalSteps, id: \.self) { index in
                    StepDot(
                        isCompleted: index < currentStep,
                        isCurrent: index == currentStep - 1
                    )
                    
                    if index < totalSteps - 1 {
                        StepLine(isCompleted: index < currentStep - 1)
                    }
                }
            }
            
            HStack {
                ForEach(0..<totalSteps, id: \.self) { index in
                    Text(labels[index])
                        .font(.system(size: 10, weight: index == currentStep - 1 ? .semibold : .regular))
                        .foregroundColor(index <= currentStep - 1 ? SpaceXTheme.accent : SpaceXTheme.textMuted)
                        .frame(maxWidth: .infinity)
                }
            }
        }
        .padding(.vertical, SpaceXTheme.spacingSM)
    }
}

struct StepDot: View {
    let isCompleted: Bool
    let isCurrent: Bool
    
    var body: some View {
        ZStack {
            Circle()
                .fill(isCompleted || isCurrent ? SpaceXTheme.accent : Color.white.opacity(0.1))
                .frame(width: isCurrent ? 16 : 12, height: isCurrent ? 16 : 12)
            
            if isCompleted {
                Image(systemName: "checkmark")
                    .font(.system(size: 8, weight: .bold))
                    .foregroundColor(.white)
            }
        }
    }
}

struct StepLine: View {
    let isCompleted: Bool
    
    var body: some View {
        Rectangle()
            .fill(isCompleted ? SpaceXTheme.accent : Color.white.opacity(0.1))
            .frame(height: 2)
            .frame(maxWidth: .infinity)
    }
}

// MARK: - Editor View

struct EditorView: View {
    @ObservedObject var model: ChimeKitModel
    @ObservedObject var player: AudioPlayerManager
    
    var body: some View {
        VStack(spacing: SpaceXTheme.spacingLG) {
            // Mode selector
            ModeSelector(selected: $model.mode)
            
            // Waveform with playback
            WaveformSection(model: model, player: player)
            
            // Loudness
            LoudnessSelector(selected: $model.loudness)
            
            // Filename
            FilenameEditor(model: model)
        }
    }
}

struct ModeSelector: View {
    @Binding var selected: ChimeMode
    
    var body: some View {
        VStack(alignment: .leading, spacing: SpaceXTheme.spacingSM) {
            Text("Sound Type")
                .font(SpaceXTheme.fontCaption)
                .foregroundColor(SpaceXTheme.textMuted)
            
            HStack(spacing: SpaceXTheme.spacingSM) {
                ForEach(ChimeMode.allCases) { mode in
                    ModeCard(mode: mode, isSelected: selected == mode) {
                        withAnimation(.spring(duration: 0.3)) {
                            selected = mode
                        }
                    }
                }
            }
        }
    }
}

struct ModeCard: View {
    let mode: ChimeMode
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: SpaceXTheme.spacingXS) {
                Image(systemName: mode == .lock ? "lock.fill" : "horn.fill")
                    .font(.system(size: 28))
                
                Text(mode.label)
                    .font(.system(size: 14, weight: .semibold))
                
                Text("≤\(Int(mode.recommendedMaxSeconds))s")
                    .font(.system(size: 11))
                    .foregroundColor(SpaceXTheme.textMuted)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, SpaceXTheme.spacingMD)
            .background(isSelected ? SpaceXTheme.accent.opacity(0.15) : SpaceXTheme.surface)
            .overlay(
                RoundedRectangle(cornerRadius: SpaceXTheme.cornerRadius)
                    .stroke(isSelected ? SpaceXTheme.accent : Color.clear, lineWidth: 2)
            )
            .cornerRadius(SpaceXTheme.cornerRadius)
        }
        .foregroundColor(isSelected ? SpaceXTheme.accent : SpaceXTheme.textSecondary)
    }
}

struct WaveformSection: View {
    @ObservedObject var model: ChimeKitModel
    @ObservedObject var player: AudioPlayerManager
    
    var body: some View {
        VStack(spacing: SpaceXTheme.spacingSM) {
            // Time labels
            HStack {
                Text("Start: \(formatTime(model.trimStart * model.audioDuration))")
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundColor(SpaceXTheme.textMuted)
                
                Spacer()
                
                Text("Duration: \(formatTime(model.trimmedDuration))")
                    .font(.system(size: 11, weight: .semibold, design: .monospaced))
                    .foregroundColor(SpaceXTheme.accent)
                
                Spacer()
                
                Text("End: \(formatTime(model.trimEnd * model.audioDuration))")
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundColor(SpaceXTheme.textMuted)
            }
            
            // Waveform
            if !model.waveformData.isEmpty {
                ZoomableWaveformView(
                    amplitudes: model.waveformData,
                    trimStart: $model.trimStart,
                    trimEnd: $model.trimEnd,
                    playheadPosition: player.duration > 0 ? player.currentTime / player.duration : 0,
                    onTrimChanged: { start, end in
                        model.trimStart = start
                        model.trimEnd = end
                    },
                    onPlayheadChanged: { position in
                        player.seek(to: position * player.duration)
                    }
                )
                .frame(height: 140)
                .spacexCard()
                
                // Snap to zero crossing button
                Button("✨ Snap Trim (Remove Clicks)") {
                    Task {
                        await model.snapToZeroCrossings()
                    }
                }
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(SpaceXTheme.accent)
                .frame(maxWidth: .infinity, alignment: .trailing)
            }
            
            // Transport controls
            TransportControls(
                player: player,
                onPlayTrimmed: {
                    if player.isPlaying {
                        player.pause()
                    } else {
                        model.playTrimmedPreview(using: player)
                    }
                },
                onPlayFull: {
                    if player.isPlaying {
                        player.pause()
                    } else {
                        player.play()
                    }
                }
            )
        }
    }
    
    private func formatTime(_ time: Double) -> String {
        let seconds = Int(time)
        let ms = Int((time - Double(seconds)) * 100)
        return String(format: "%d.%02d", seconds, ms)
    }
}

struct LoudnessSelector: View {
    @Binding var selected: LoudnessPreset
    
    var body: some View {
        VStack(alignment: .leading, spacing: SpaceXTheme.spacingSM) {
            Text("Volume Boost")
                .font(SpaceXTheme.fontCaption)
                .foregroundColor(SpaceXTheme.textMuted)
            
            HStack(spacing: SpaceXTheme.spacingSM) {
                ForEach(LoudnessPreset.allCases) { preset in
                    LoudnessButton(
                        preset: preset,
                        isSelected: selected == preset
                    ) {
                        withAnimation(.spring(duration: 0.2)) {
                            selected = preset
                        }
                    }
                }
            }
        }
    }
}

struct FilenameEditor: View {
    @ObservedObject var model: ChimeKitModel
    @State private var isEditing = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: SpaceXTheme.spacingSM) {
            HStack {
                Text("Filename")
                    .font(SpaceXTheme.fontCaption)
                    .foregroundColor(SpaceXTheme.textMuted)
                
                Spacer()
                
                if !model.filename.isValidTeslaFilename {
                    Label("Invalid", systemImage: "exclamationmark.triangle.fill")
                        .font(.system(size: 11))
                        .foregroundColor(SpaceXTheme.warning)
                }
            }
            
            HStack(spacing: SpaceXTheme.spacingSM) {
                TextField("filename", text: $model.filename)
                    .font(.system(size: 16, design: .monospaced))
                    .textFieldStyle(SpaceXTextFieldStyle())
                    .autocapitalization(.none)
                    .disableAutocorrection(true)
                
                if !model.filename.isValidTeslaFilename {
                    Button("Fix") {
                        withAnimation {
                            model.autoFixFilename()
                        }
                    }
                    .buttonStyle(SpaceXSmallButtonStyle())
                }
            }
            
            Text("Use: a-z, 0-9, _, -, .")
                .font(.system(size: 11))
                .foregroundColor(SpaceXTheme.textMuted)
        }
    }
}

// MARK: - Action Bar

struct ActionBar: View {
    @ObservedObject var model: ChimeKitModel
    @Binding var isExporting: Bool
    @Binding var showingQRShare: Bool
    let onExport: () -> Void
    let onReimport: () -> Void
    
    var body: some View {
        HStack(spacing: SpaceXTheme.spacingMD) {
            Button(action: onReimport) {
                Image(systemName: "arrow.triangle.2.circlepath")
                    .font(.system(size: 18))
                    .frame(width: 50, height: 50)
                    .background(SpaceXTheme.surfaceElevated)
                    .foregroundColor(SpaceXTheme.textSecondary)
                    .cornerRadius(12)
            }
            
            Button(action: { showingQRShare = true }) {
                Image(systemName: "qrcode")
                    .font(.system(size: 18))
                    .frame(width: 50, height: 50)
                    .background(SpaceXTheme.surfaceElevated)
                    .foregroundColor(SpaceXTheme.accent)
                    .cornerRadius(12)
            }
            
            SpaceXPrimaryButton(
                title: isExporting ? "Exporting..." : "Export to USB",
                icon: isExporting ? nil : "externaldrive.fill",
                action: onExport,
                isEnabled: model.isReadyToExport && !isExporting
            )
        }
    }
}

// MARK: - Document Picker Sheet

struct DocumentPickerSheet: View {
    @ObservedObject var model: ChimeKitModel
    @ObservedObject var player: AudioPlayerManager
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        ImporterView(model: model)
            .onChange(of: model.audioURL) { _ in
                if model.audioURL != nil {
                    dismiss()
                }
            }
    }
}

// MARK: - USB Wizard Flow

struct USBWizardFlow: View {
    @Binding var isPresented: Bool
    @ObservedObject var model: ChimeKitModel
    @ObservedObject var player: AudioPlayerManager
    
    var body: some View {
        USBWizardView(isPresented: $isPresented) {
            Task {
                try? await model.export()
            }
        }
    }
}

// MARK: - Success Overlay

struct SuccessOverlay: View {
    var body: some View {
        ZStack {
            Color.black.opacity(0.7)
                .ignoresSafeArea()
            
            VStack(spacing: SpaceXTheme.spacingLG) {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 80))
                    .foregroundColor(SpaceXTheme.success)
                
                Text("Export Complete")
                    .font(SpaceXTheme.fontHeadline)
                    .foregroundColor(.white)
                
                Text("Your lock sound is ready for Tesla")
                    .font(SpaceXTheme.fontBody)
                    .foregroundColor(SpaceXTheme.textSecondary)
            }
            .padding(SpaceXTheme.spacingXL)
            .background(SpaceXTheme.surface)
            .cornerRadius(SpaceXTheme.cornerRadius)
            .shadow(color: Color.black.opacity(0.5), radius: 20)
        }
    }
}
