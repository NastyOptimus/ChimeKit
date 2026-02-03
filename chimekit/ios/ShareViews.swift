import SwiftUI
import CoreImage.CIFilterBuiltins

struct QRShareSheet: View {
    let audioURL: URL
    let filename: String
    @Binding var isPresented: Bool
    
    @State private var qrImage: UIImage?
    @State private var shareURL: String = ""
    
    var body: some View {
        NavigationView {
            ZStack {
                SpaceXTheme.background.ignoresSafeArea()
                
                VStack(spacing: SpaceXTheme.spacingLG) {
                    Text("Share Your Lock Sound")
                        .font(SpaceXTheme.fontHeadline)
                        .foregroundColor(.white)
                    
                    Text("Scan to import on another device")
                        .font(SpaceXTheme.fontBody)
                        .foregroundColor(SpaceXTheme.textSecondary)
                    
                    if let qrImage = qrImage {
                        Image(uiImage: qrImage)
                            .resizable()
                            .interpolation(.none)
                            .frame(width: 250, height: 250)
                            .padding()
                            .background(Color.white)
                            .cornerRadius(SpaceXTheme.cornerRadius)
                    } else {
                        ProgressView()
                            .frame(width: 250, height: 250)
                    }
                    
                    VStack(spacing: SpaceXTheme.spacingSM) {
                        Text(filename)
                            .font(.system(size: 14, design: .monospaced))
                            .foregroundColor(SpaceXTheme.textSecondary)
                        
                        Text("Anyone with ChimeKit can scan this")
                            .font(SpaceXTheme.fontCaption)
                            .foregroundColor(SpaceXTheme.textMuted)
                    }
                    
                    Spacer()
                    
                    SpaceXPrimaryButton(
                        title: "Done",
                        icon: "checkmark",
                        action: { isPresented = false }
                    )
                }
                .padding()
            }
            .navigationBarHidden(true)
        }
        .onAppear {
            generateQRCode()
        }
    }
    
    private func generateQRCode() {
        Task {
            // In a real app, you'd upload the file to a server and get a URL
            // For now, we'll generate a placeholder QR with metadata
            let metadata = [
                "app": "ChimeKit",
                "version": "1.0",
                "filename": filename,
                "timestamp": Date().timeIntervalSince1970
            ] as [String : Any]
            
            if let jsonData = try? JSONSerialization.data(withJSONObject: metadata),
               let jsonString = String(data: jsonData, encoding: .utf8) {
                shareURL = "chimekit://import?data=" + jsonString.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed)!
                qrImage = createQRCode(from: shareURL)
            }
        }
    }
    
    private func createQRCode(from string: String) -> UIImage? {
        let context = CIContext()
        let filter = CIFilter.qrCodeGenerator()
        filter.message = Data(string.utf8)
        filter.correctionLevel = "M"
        
        if let outputImage = filter.outputImage {
            let scaledImage = outputImage.transformed(by: CGAffineTransform(scaleX: 10, y: 10))
            
            if let cgImage = context.createCGImage(scaledImage, from: scaledImage.extent) {
                return UIImage(cgImage: cgImage)
            }
        }
        
        return nil
    }
}

// MARK: - Preset Selector View

struct PresetSelectorView: View {
    @ObservedObject var model: ChimeKitModel
    @Binding var isPresented: Bool
    @State private var isGenerating = false
    
    var body: some View {
        NavigationView {
            ZStack {
                SpaceXTheme.background.ignoresSafeArea()
                
                ScrollView {
                    VStack(spacing: SpaceXTheme.spacingLG) {
                        headerSection
                        
                        LazyVGrid(
                            columns: [GridItem(.flexible()), GridItem(.flexible())],
                            spacing: SpaceXTheme.spacingMD
                        ) {
                            ForEach(SoundPreset.allCases) { preset in
                                PresetCard(
                                    preset: preset,
                                    isGenerating: isGenerating
                                ) {
                                    selectPreset(preset)
                                }
                            }
                        }
                    }
                    .padding()
                }
            }
            .navigationTitle("Starter Sounds")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Close") {
                        isPresented = false
                    }
                    .foregroundColor(SpaceXTheme.textSecondary)
                }
            }
        }
    }
    
    private var headerSection: some View {
        VStack(spacing: SpaceXTheme.spacingSM) {
            Image(systemName: "wand.and.stars")
                .font(.system(size: 50))
                .foregroundColor(SpaceXTheme.accent)
                .spacexGlow()
            
            Text("Choose a Starter Sound")
                .font(SpaceXTheme.fontHeadline)
                .foregroundColor(.white)
            
            Text("Or import your own audio")
                .font(SpaceXTheme.fontBody)
                .foregroundColor(SpaceXTheme.textSecondary)
        }
        .padding(.vertical)
    }
    
    private func selectPreset(_ preset: SoundPreset) {
        guard !isGenerating else { return }
        
        Task {
            isGenerating = true
            defer { isGenerating = false }
            
            do {
                let url = try await PresetSoundGenerator.shared.generate(preset)
                await model.loadAudio(from: url)
                await MainActor.run {
                    isPresented = false
                }
            } catch {
                // Handle error
            }
        }
    }
}

struct PresetCard: View {
    let preset: SoundPreset
    let isGenerating: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: SpaceXTheme.spacingSM) {
                Image(systemName: preset.icon)
                    .font(.system(size: 32))
                    .foregroundColor(SpaceXTheme.accent)
                
                Text(preset.displayName)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(.white)
                
                Text(preset.description)
                    .font(.system(size: 11))
                    .foregroundColor(SpaceXTheme.textMuted)
                    .multilineTextAlignment(.center)
                
                Text("\(String(format: "%.1f", preset.duration))s")
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundColor(SpaceXTheme.textSecondary)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 2)
                    .background(SpaceXTheme.surfaceElevated)
                    .cornerRadius(4)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, SpaceXTheme.spacingMD)
            .background(SpaceXTheme.surface)
            .overlay(
                RoundedRectangle(cornerRadius: SpaceXTheme.cornerRadius)
                    .stroke(Color.white.opacity(0.1), lineWidth: 1)
            )
            .cornerRadius(SpaceXTheme.cornerRadius)
            .opacity(isGenerating ? 0.6 : 1)
        }
        .disabled(isGenerating)
    }
}

#Preview {
    PresetSelectorView(
        model: ChimeKitModel(),
        isPresented: .constant(true)
    )
}
