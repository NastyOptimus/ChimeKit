import SwiftUI

struct RootView: View {
    @StateObject private var model = ChimeKitModel()
    @State private var showingImporter = false
    @State private var showingUSBWizard = false
    @State private var isProcessing = false
    @State private var errorMessage: String?
    @State private var showingError = false
    
    var body: some View {
        NavigationView {
            ZStack {
                SpaceXTheme.background.ignoresSafeArea()
                
                VStack(spacing: 0) {
                    // Header
                    headerView
                    
                    ScrollView {
                        VStack(spacing: SpaceXTheme.spacingLG) {
                            if model.audioURL == nil {
                                emptyStateView
                            } else {
                                audioEditorSection
                            }
                        }
                        .padding()
                    }
                }
            }
            .navigationTitle("ChimeKit")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        showingImporter = true
                    } label: {
                        Image(systemName: "plus")
                            .font(.system(size: 18, weight: .semibold))
                    }
                }
            }
            .sheet(isPresented: $showingImporter) {
                ImporterView(model: model)
            }
            .sheet(isPresented: $showingUSBWizard) {
                USBWizardView(isPresented: $showingUSBWizard) {
                    performExport()
                }
            }
            .alert("Error", isPresented: $showingError) {
                Button("OK") {}
            } message: {
                Text(errorMessage ?? "Unknown error")
            }
        }
    }
    
    // MARK: - Header
    
    private var headerView: some View {
        VStack(spacing: SpaceXTheme.spacingXS) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Custom Tesla Sounds")
                        .font(SpaceXTheme.fontCaption)
                        .foregroundColor(SpaceXTheme.textMuted)
                    
                    if let url = model.audioURL {
                        Text(url.lastPathComponent)
                            .font(SpaceXTheme.fontBody)
                            .foregroundColor(SpaceXTheme.textSecondary)
                            .lineLimit(1)
                    }
                }
                
                Spacer()
                
                if isProcessing {
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle(tint: SpaceXTheme.accent))
                }
            }
        }
        .padding(.horizontal)
        .padding(.vertical, SpaceXTheme.spacingSM)
        .background(SpaceXTheme.surface)
    }
    
    // MARK: - Empty State
    
    private var emptyStateView: some View {
        VStack(spacing: SpaceXTheme.spacingXL) {
            Spacer()
            
            VStack(spacing: SpaceXTheme.spacingLG) {
                Image(systemName: "waveform")
                    .font(.system(size: 100))
                    .foregroundColor(SpaceXTheme.accent)
                    .spacexGlow()
                
                VStack(spacing: SpaceXTheme.spacingSM) {
                    Text("Create Custom Lock Sounds")
                        .font(SpaceXTheme.fontHeadline)
                        .foregroundColor(.white)
                    
                    Text("Import any audio file and turn it into a Tesla-compatible lock chime or horn sound.")
                        .font(SpaceXTheme.fontBody)
                        .foregroundColor(SpaceXTheme.textSecondary)
                        .multilineTextAlignment(.center)
                }
            }
            
            Spacer()
            
            SpaceXPrimaryButton(
                title: "Import Sound",
                icon: "arrow.down.circle.fill",
                action: { showingImporter = true }
            )
        }
        .padding(.vertical, SpaceXTheme.spacingXL)
    }
    
    // MARK: - Audio Editor
    
    private var audioEditorSection: some View {
        VStack(spacing: SpaceXTheme.spacingLG) {
            // Mode selector
            modeSelector
            
            // Waveform (if loaded)
            if !model.waveformData.isEmpty {
                waveformSection
            }
            
            // Loudness preset
            loudnessSection
            
            // Filename
            filenameSection
            
            // Action buttons
            VStack(spacing: SpaceXTheme.spacingMD) {
                SpaceXPrimaryButton(
                    title: "Export to USB",
                    icon: "externaldrive.fill",
                    action: { showingUSBWizard = true },
                    isEnabled: !isProcessing
                )
                
                SpaceXSecondaryButton(
                    title: "Choose Different Sound",
                    icon: "arrow.clockwise",
                    action: { showingImporter = true }
                )
            }
        }
    }
    
    private var modeSelector: some View {
        VStack(alignment: .leading, spacing: SpaceXTheme.spacingSM) {
            SpaceXLabel(text: "Mode", icon: "speaker.wave.2.fill")
            
            HStack(spacing: SpaceXTheme.spacingSM) {
                ModeButton(
                    title: "Lock Sound",
                    subtitle: "Plays when locking",
                    icon: "lock.fill",
                    isSelected: model.mode == .lock
                ) {
                    model.mode = .lock
                }
                
                ModeButton(
                    title: "Horn",
                    subtitle: "≤5 seconds",
                    icon: "horn.fill",
                    isSelected: model.mode == .horn
                ) {
                    model.mode = .horn
                }
            }
        }
    }
    
    private var waveformSection: some View {
        VStack(alignment: .leading, spacing: SpaceXTheme.spacingSM) {
            SpaceXLabel(text: "Trim", icon: "scissors")
            
            WaveformView(
                amplitudes: model.waveformData,
                trimStart: model.trimStart,
                trimEnd: model.trimEnd,
                onTrimChanged: { start, end in
                    model.trimStart = start
                    model.trimEnd = end
                }
            )
            .frame(height: 100)
            .spacexCard()
            
            HStack {
                Text("Duration: \(String(format: "%.2f", model.trimmedDuration))s")
                    .font(SpaceXTheme.fontCaption)
                    .foregroundColor(SpaceXTheme.textSecondary)
                
                Spacer()
                
                if model.mode == .horn && model.trimmedDuration > 5 {
                    Text("⚠️ Horn should be ≤5s")
                        .font(SpaceXTheme.fontCaption)
                        .foregroundColor(SpaceXTheme.warning)
                }
            }
        }
    }
    
    private var loudnessSection: some View {
        VStack(alignment: .leading, spacing: SpaceXTheme.spacingSM) {
            SpaceXLabel(text: "Loudness", icon: "speaker.wave.3.fill")
            
            HStack(spacing: SpaceXTheme.spacingSM) {
                ForEach(LoudnessPreset.allCases) { preset in
                    LoudnessButton(
                        preset: preset,
                        isSelected: model.loudness == preset
                    ) {
                        model.loudness = preset
                    }
                }
            }
        }
    }
    
    private var filenameSection: some View {
        VStack(alignment: .leading, spacing: SpaceXTheme.spacingSM) {
            SpaceXLabel(text: "Filename", icon: "doc.text.fill")
            
            HStack(spacing: SpaceXTheme.spacingSM) {
                TextField("sound_name", text: $model.filename)
                    .font(.system(size: 16, design: .monospaced))
                    .textFieldStyle(SpaceXTextFieldStyle())
                    .autocapitalization(.none)
                    .disableAutocorrection(true)
                
                Button("Fix") {
                    model.autoFixFilename()
                }
                .buttonStyle(SpaceXSmallButtonStyle())
                .disabled(model.filename.isValidTeslaFilename)
            }
            
            if !model.filename.isValidTeslaFilename {
                Text("Use only: a-z, 0-9, underscores, hyphens, periods")
                    .font(SpaceXTheme.fontCaption)
                    .foregroundColor(SpaceXTheme.warning)
            }
        }
    }
    
    // MARK: - Export
    
    private func performExport() {
        Task {
            isProcessing = true
            defer { isProcessing = false }
            
            do {
                try await model.export()
            } catch {
                errorMessage = error.localizedDescription
                showingError = true
            }
        }
    }
}

// MARK: - Supporting Views

struct ModeButton: View {
    let title: String
    let subtitle: String
    let icon: String
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: SpaceXTheme.spacingXS) {
                Image(systemName: icon)
                    .font(.system(size: 24))
                
                Text(title)
                    .font(.system(size: 14, weight: .semibold))
                
                Text(subtitle)
                    .font(.system(size: 11))
                    .foregroundColor(SpaceXTheme.textMuted)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, SpaceXTheme.spacingMD)
            .background(isSelected ? SpaceXTheme.accent.opacity(0.2) : SpaceXTheme.surface)
            .overlay(
                RoundedRectangle(cornerRadius: SpaceXTheme.cornerRadiusSmall)
                    .stroke(isSelected ? SpaceXTheme.accent : Color.white.opacity(0.1), lineWidth: 2)
            )
            .cornerRadius(SpaceXTheme.cornerRadiusSmall)
        }
        .foregroundColor(isSelected ? SpaceXTheme.accent : SpaceXTheme.textSecondary)
    }
}

struct LoudnessButton: View {
    let preset: LoudnessPreset
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Text(preset.label)
                    .font(.system(size: 14, weight: .semibold))
                
                Text("+\(Int(preset.gainDb))dB")
                    .font(.system(size: 11))
                    .foregroundColor(SpaceXTheme.textMuted)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, SpaceXTheme.spacingSM)
            .background(isSelected ? SpaceXTheme.accent : SpaceXTheme.surface)
            .cornerRadius(SpaceXTheme.cornerRadiusSmall)
        }
        .foregroundColor(isSelected ? .white : SpaceXTheme.textSecondary)
    }
}

// MARK: - Text Field Style

struct SpaceXTextFieldStyle: TextFieldStyle {
    func _body(configuration: TextField<_self._Label>) -> some View {
        configuration
            .padding(SpaceXTheme.spacingSM)
            .background(SpaceXTheme.surface)
            .cornerRadius(SpaceXTheme.cornerRadiusSmall)
            .overlay(
                RoundedRectangle(cornerRadius: SpaceXTheme.cornerRadiusSmall)
                    .stroke(Color.white.opacity(0.1), lineWidth: 1)
            )
            .foregroundColor(.white)
    }
}

struct SpaceXSmallButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 13, weight: .semibold))
            .foregroundColor(.white)
            .padding(.horizontal, SpaceXTheme.spacingMD)
            .padding(.vertical, SpaceXTheme.spacingSM)
            .background(SpaceXTheme.accent)
            .cornerRadius(SpaceXTheme.cornerRadiusSmall)
            .opacity(configuration.isPressed ? 0.8 : 1)
    }
}

struct RootView_Previews: PreviewProvider {
    static var previews: some View {
        RootView()
            .preferredColorScheme(.dark)
    }
}
