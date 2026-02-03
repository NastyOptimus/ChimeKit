import SwiftUI

struct RootView: View {
    @StateObject private var model = ChimeKitModel()
    @StateObject private var player = AudioPlayerManager()
    
    @State private var selectedTab = 0
    @State private var showingImporter = false
    @State private var showingUSBWizard = false
    @State private var showingPresetSelector = false
    @State private var showingQRShare = false
    @State private var showingColorPicker = false
    @State private var showingTransferGuide = false
    @State private var isExporting = false
    @State private var showSuccess = false
    @AppStorage("appAccentColor") private var accentColorHex: String = "#00B4D8"
    
    var accentColor: Color {
        Color(hex: accentColorHex) ?? SpaceXTheme.accent
    }
    
    var body: some View {
        TabView(selection: $selectedTab) {
            // Main Editor Tab
            NavigationView {
                editorTabContent
                    .navigationTitle("ChimeKit")
                    .navigationBarTitleDisplayMode(.large)
                    .toolbar {
                        ToolbarItem(placement: .navigationBarTrailing) {
                            Button {
                                showingColorPicker = true
                            } label: {
                                Circle()
                                    .fill(accentColor)
                                    .frame(width: 24, height: 24)
                                    .overlay(
                                        Circle()
                                            .stroke(Color.white.opacity(0.3), lineWidth: 1)
                                    )
                            }
                        }
                    }
            }
            .tabItem {
                Label("Create", systemImage: "waveform")
            }
            .tag(0)
            
            // Quickstart Library Tab
            NavigationView {
                QuickstartLibraryView()
            }
            .tabItem {
                Label("Library", systemImage: "music.note.list")
            }
            .tag(1)
            
            // Instructions Tab
            NavigationView {
                InstructionsMenuView()
            }
            .tabItem {
                Label("Guide", systemImage: "book.fill")
            }
            .tag(2)
        }
        .accentColor(accentColor)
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
        .sheet(isPresented: $showingColorPicker) {
            ColorWheelSheet(isPresented: $showingColorPicker, selectedColor: Binding(
                get: { accentColor },
                set: { newColor in
                    if let hex = newColor.toHex() {
                        accentColorHex = hex
                    }
                }
            ))
        }
        .sheet(isPresented: $showingTransferGuide) {
            TransferInstructionsView()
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
        .onChange(of: model.audioURL) { _ in
            if let url = model.audioURL {
                Task {
                    try? await player.load(url: url)
                }
            }
        }
    }
    
    // MARK: - Editor Tab Content
    
    private var editorTabContent: some View {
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
                                onPreset: { showingPresetSelector = true },
                                onLibrary: { selectedTab = 1 }
                            )
                        } else {
                            MainEditorView(model: model, player: player)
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
    let onLibrary: () -> Void
    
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
                    title: "Browse Sound Library",
                    icon: "music.note.list",
                    action: onLibrary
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

// MARK: - Main Editor View

struct MainEditorView: View {
    @ObservedObject var model: ChimeKitModel
    @ObservedObject var player: AudioPlayerManager
    
    var body: some View {
        VStack(spacing: SpaceXTheme.spacingLG) {
            // Mode selector
            ModeSelector(selected: $model.mode)
            
            // Waveform with playback
            WaveformSection(model: model, player: player)
            
            // Loudness & Normalization
            AudioEnhancementSection(model: model)
            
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

struct AudioEnhancementSection: View {
    @ObservedObject var model: ChimeKitModel
    
    var body: some View {
        VStack(alignment: .leading, spacing: SpaceXTheme.spacingSM) {
            // Normalization toggle
            HStack {
                Image(systemName: "waveform")
                    .foregroundColor(SpaceXTheme.accent)
                
                Toggle("Auto-Normalize", isOn: $model.enableNormalization)
                    .toggleStyle(SwitchToggleStyle(tint: SpaceXTheme.accent))
                    .font(SpaceXTheme.fontBody)
                
                Spacer()
                
                Button(action: {
                    // Show info about normalization
                }) {
                    Image(systemName: "info.circle")
                        .foregroundColor(SpaceXTheme.textSecondary)
                }
            }
            
            Text("Balances loudness to broadcast standard (-14 LUFS)")
                .font(SpaceXTheme.fontCaption)
                .foregroundColor(SpaceXTheme.textSecondary)
            
            Divider()
                .background(SpaceXTheme.textSecondary.opacity(0.3))
            
            // Loudness preset
            Text("Volume Boost")
                .font(SpaceXTheme.fontCaption)
                .foregroundColor(SpaceXTheme.textMuted)
            
            HStack(spacing: SpaceXTheme.spacingSM) {
                ForEach(LoudnessPreset.allCases) { preset in
                    LoudnessButton(
                        preset: preset,
                        isSelected: model.loudness == preset
                    ) {
                        withAnimation(.spring(duration: 0.2)) {
                            model.loudness = preset
                        }
                    }
                }
            }
            
            Text(model.loudness.description)
                .font(SpaceXTheme.fontCaption)
                .foregroundColor(SpaceXTheme.textSecondary)
        }
        .padding()
        .spacexCard()
    }
}

struct FilenameEditor: View {
    @ObservedObject var model: ChimeKitModel
    
    var body: some View {
        VStack(alignment: .leading, spacing: SpaceXTheme.spacingSM) {
            HStack {
                Text("Filename")
                    .font(SpaceXTheme.fontCaption)
                    .foregroundColor(SpaceXTheme.textMuted)
                
                Spacer()
                
                if !model.filenameValidation.isOk {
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
                    .onChange(of: model.filename) { _ in
                        model.validateFilename()
                    }
                
                if !model.filenameValidation.isOk {
                    Button("Fix") {
                        withAnimation {
                            model.autoFixFilename()
                        }
                    }
                    .buttonStyle(SpaceXSmallButtonStyle())
                }
            }
            
            Text(model.filenameValidation.isOk ? "Ready to export" : model.filenameValidation.message)
                .font(.system(size: 11))
                .foregroundColor(model.filenameValidation.isOk ? SpaceXTheme.success : SpaceXTheme.textMuted)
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

// MARK: - Instructions Menu View

struct InstructionsMenuView: View {
    var body: some View {
        ZStack {
            SpaceXTheme.background.ignoresSafeArea()
            
            List {
                Section(header: Text("Getting Started").foregroundColor(SpaceXTheme.textSecondary)) {
                    NavigationLink(destination: TeslaGuideView(isPresented: .constant(true))) {
                        Label("Tesla Installation Guide", systemImage: "car.fill")
                    }
                    
                    NavigationLink(destination: TransferInstructionsView()) {
                        Label("Transfer to USB", systemImage: "externaldrive.fill")
                    }
                }
                
                Section(header: Text("Quick Reference").foregroundColor(SpaceXTheme.textSecondary)) {
                    HStack {
                        Label("USB Format", systemImage: "externaldrive.badge.checkmark")
                        Spacer()
                        Text("exFAT or FAT32")
                            .foregroundColor(SpaceXTheme.textSecondary)
                    }
                    
                    HStack {
                        Label("Folder Name", systemImage: "folder.fill")
                        Spacer()
                        Text("Boombox")
                            .foregroundColor(SpaceXTheme.textSecondary)
                    }
                    
                    HStack {
                        Label("Max Sounds", systemImage: "number")
                        Spacer()
                        Text("First 5 alphabetically")
                            .foregroundColor(SpaceXTheme.textSecondary)
                    }
                    
                    HStack {
                        Label("File Types", systemImage: "doc.fill")
                        Spacer()
                        Text(".m4a, .wav, .mp3")
                            .foregroundColor(SpaceXTheme.textSecondary)
                    }
                }
                
                Section(header: Text("Tips").foregroundColor(SpaceXTheme.textSecondary)) {
                    VStack(alignment: .leading, spacing: SpaceXTheme.spacingSM) {
                        TipRow(icon: "textformat.abc", text: "Use numbers for ordering: 01_sound, 02_sound")
                        TipRow(icon: "scissors", text: "Keep lock sounds under 2 seconds")
                        TipRow(icon: "waveform", text: "Enable Auto-Normalize for consistent volume")
                        TipRow(icon: "exclamationmark.triangle", text: "Boombox folder cannot be shared with Dashcam")
                    }
                }
            }
            .listStyle(InsetGroupedListStyle())
        }
        .navigationTitle("Instructions")
    }
}

struct TipRow: View {
    let icon: String
    let text: String
    
    var body: some View {
        HStack(spacing: SpaceXTheme.spacingSM) {
            Image(systemName: icon)
                .foregroundColor(SpaceXTheme.accent)
                .frame(width: 24)
            
            Text(text)
                .font(SpaceXTheme.fontBody)
                .foregroundColor(.white)
        }
        .padding(.vertical, 4)
    }
}

// MARK: - Color Extensions

extension Color {
    init?(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3: // RGB (12-bit)
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6: // RGB (24-bit)
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8: // ARGB (32-bit)
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            return nil
        }
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue:  Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
    
    func toHex() -> String? {
        let uic = UIColor(self)
        guard let components = uic.cgColor.components, components.count >= 3 else {
            return nil
        }
        let r = Float(components[0])
        let g = Float(components[1])
        let b = Float(components[2])
        return String(format: "%02lX%02lX%02lX", lroundf(r * 255), lroundf(g * 255), lroundf(b * 255))
    }
}

struct RootView_Previews: PreviewProvider {
    static var previews: some View {
        RootView()
    }
}
