import SwiftUI

struct EditorView: View {
    @ObservedObject var model: ChimeKitModel
    @State private var showUSBWizard = false
    @State private var showTeslaGuide = false
    @State private var isExporting = false
    @State private var exportError: Error?
    @State private var showError = false

    var body: some View {
        VStack(spacing: SpaceXTheme.spacingLG) {
            // Mode indicator
            modeHeader
            
            // Waveform trim view
            waveformSection
                .frame(height: 180)
            
            // Settings
            settingsSection
            
            Spacer()
            
            // Export buttons
            exportSection
        }
        .padding(SpaceXTheme.spacingMD)
        .navigationTitle("Edit Sound")
        .sheet(isPresented: $showUSBWizard) {
            USBWizardView(isPresented: $showUSBWizard) {
                Task { await performExport() }
            }
        }
        .sheet(isPresented: $showTeslaGuide) {
            TeslaGuideView(isPresented: $showTeslaGuide)
        }
        .alert("Export Error", isPresented: $showError, presenting: exportError) { _ in
            Button("OK") {}
        } message: { error in
            Text(error.localizedDescription)
        }
    }
    
    // MARK: - Mode Header
    
    private var modeHeader: some View {
        VStack(alignment: .leading, spacing: SpaceXTheme.spacingSM) {
            HStack {
                Image(systemName: model.mode == .lock ? "lock.fill" : "speaker.wave.3.fill")
                    .foregroundColor(SpaceXTheme.accent)
                
                Text(model.mode.label)
                    .font(SpaceXTheme.fontHeadline)
                    .foregroundColor(.white)
                
                Spacer()
                
                Text("Max \(Int(model.mode.recommendedMaxSeconds))s")
                    .font(SpaceXTheme.fontCaption)
                    .foregroundColor(SpaceXTheme.textSecondary)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(SpaceXTheme.surface)
                    .cornerRadius(SpaceXTheme.cornerRadiusSmall)
            }
            
            Text(modeDescription)
                .font(SpaceXTheme.fontCaption)
                .foregroundColor(SpaceXTheme.textSecondary)
        }
        .padding()
        .spacexCard()
    }
    
    private var modeDescription: String {
        switch model.mode {
        case .lock:
            return "Plays when you lock your Tesla. Keep it short and sweet."
        case .horn:
            return "Replaces your horn sound. Maximum 5 seconds."
        }
    }
    
    // MARK: - Waveform Section
    
    private var waveformSection: some View {
        VStack(spacing: 0) {
            if model.isLoadingWaveform {
                ProgressView()
                    .progressViewStyle(CircularProgressViewStyle(tint: SpaceXTheme.accent))
            } else if !model.waveformData.isEmpty {
                WaveformTrimView(
                    waveform: model.waveformData,
                    trimStart: $model.trimStart,
                    trimEnd: $model.trimEnd
                )
            } else {
                Text("No audio loaded")
                    .foregroundColor(SpaceXTheme.textSecondary)
            }
        }
        .spacexCard()
    }
    
    // MARK: - Settings Section
    
    private var settingsSection: some View {
        VStack(alignment: .leading, spacing: SpaceXTheme.spacingLG) {
            // Normalization toggle
            VStack(alignment: .leading, spacing: SpaceXTheme.spacingSM) {
                HStack {
                    Image(systemName: "waveform")
                        .foregroundColor(SpaceXTheme.accent)
                    
                    Toggle("Auto-Normalize", isOn: $model.enableNormalization)
                        .toggleStyle(SwitchToggleStyle(tint: SpaceXTheme.accent))
                        .font(SpaceXTheme.fontBody)
                }
                
                Text("Balances loudness to -14 LUFS (broadcast standard)")
                    .font(SpaceXTheme.fontCaption)
                    .foregroundColor(SpaceXTheme.textSecondary)
            }
            
            Divider()
                .background(SpaceXTheme.textSecondary.opacity(0.3))
            
            // Loudness preset
            VStack(alignment: .leading, spacing: SpaceXTheme.spacingSM) {
                Text("Loudness Boost")
                    .font(SpaceXTheme.fontBody)
                    .foregroundColor(.white)
                
                Picker("Loudness", selection: $model.loudness) {
                    ForEach(LoudnessPreset.allCases) { preset in
                        Text(preset.label).tag(preset)
                    }
                }
                .pickerStyle(SegmentedPickerStyle())
                
                Text(model.loudness.description)
                    .font(SpaceXTheme.fontCaption)
                    .foregroundColor(SpaceXTheme.textSecondary)
            }
            
            Divider()
                .background(SpaceXTheme.textSecondary.opacity(0.3))
            
            // Filename
            VStack(alignment: .leading, spacing: SpaceXTheme.spacingSM) {
                HStack {
                    Text("Filename")
                        .font(SpaceXTheme.fontBody)
                        .foregroundColor(.white)
                    
                    Spacer()
                    
                    if model.filenameValidation.isOk {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(SpaceXTheme.success)
                    } else {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .foregroundColor(SpaceXTheme.warning)
                    }
                }
                
                TextField("my_lock_sound", text: $model.filename)
                    .textFieldStyle(SpaceXTextFieldStyle())
                    .autocapitalization(.none)
                    .disableAutocorrection(true)
                
                if !model.filenameValidation.isOk {
                    Text(model.filenameValidation.message)
                        .font(SpaceXTheme.fontCaption)
                        .foregroundColor(SpaceXTheme.warning)
                }
                
                Text("Only a-z, 0-9, hyphens, underscores, and periods allowed")
                    .font(SpaceXTheme.fontCaption)
                    .foregroundColor(SpaceXTheme.textSecondary)
            }
        }
        .padding()
        .spacexCard()
    }
    
    // MARK: - Export Section
    
    private var exportSection: some View {
        VStack(spacing: SpaceXTheme.spacingSM) {
            HStack(spacing: SpaceXTheme.spacingMD) {
                // Help button
                SpaceXSecondaryButton(
                    title: "How To",
                    icon: "questionmark.circle",
                    action: { showTeslaGuide = true }
                )
                
                // Export button
                SpaceXPrimaryButton(
                    title: isExporting ? "Exporting..." : "Export to USB",
                    icon: isExporting ? "arrow.clockwise" : "externaldrive.fill",
                    action: { showUSBWizard = true }
                )
                .disabled(!model.isReadyToExport || isExporting)
            }
            
            Text("USB drive with Boombox folder required")
                .font(SpaceXTheme.fontCaption)
                .foregroundColor(SpaceXTheme.textSecondary)
        }
    }
    
    // MARK: - Export Action
    
    private func performExport() async {
        isExporting = true
        defer { isExporting = false }
        
        do {
            try await model.export()
        } catch {
            await MainActor.run {
                exportError = error
                showError = true
            }
        }
    }
}

// MARK: - Text Field Style

struct SpaceXTextFieldStyle: TextFieldStyle {
    func _body(configuration: TextField<_self._Label>) -> some View {
        configuration
            .padding(12)
            .background(SpaceXTheme.surface)
            .foregroundColor(.white)
            .cornerRadius(SpaceXTheme.cornerRadiusSmall)
            .overlay(
                RoundedRectangle(cornerRadius: SpaceXTheme.cornerRadiusSmall)
                    .stroke(SpaceXTheme.accent.opacity(0.3), lineWidth: 1)
            )
    }
}

// MARK: - Preview

struct EditorView_Previews: PreviewProvider {
    static var previews: some View {
        NavigationView {
            EditorView(model: ChimeKitModel())
        }
        .preferredColorScheme(.dark)
    }
}
