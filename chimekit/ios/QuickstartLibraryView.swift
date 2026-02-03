import SwiftUI
import AVFoundation

struct QuickstartLibraryView: View {
    @State private var selectedCategory: SoundCategory = .featured
    @State private var showingTransferInstructions = false
    @State private var selectedSound: LibrarySound?
    @State private var isPlaying = false
    @State private var downloadedSounds: Set<UUID> = []
    
    enum SoundCategory: String, CaseIterable, Identifiable {
        case featured = "Featured"
        case sciFi = "Sci-Fi"
        case nature = "Nature"
        case musical = "Musical"
        case meme = "Meme"
        
        var id: String { rawValue }
        var icon: String {
            switch self {
            case .featured: return "star.fill"
            case .sciFi: return "sparkles"
            case .nature: return "leaf.fill"
            case .musical: return "music.note"
            case .meme: return "face.smiling"
            }
        }
    }
    
    var body: some View {
        NavigationView {
            ZStack {
                SpaceXTheme.background.ignoresSafeArea()
                
                VStack(spacing: 0) {
                    // Category picker
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: SpaceXTheme.spacingSM) {
                            ForEach(SoundCategory.allCases) { category in
                                CategoryButton(
                                    title: category.rawValue,
                                    icon: category.icon,
                                    isSelected: selectedCategory == category
                                ) {
                                    withAnimation {
                                        selectedCategory = category
                                    }
                                }
                            }
                        }
                        .padding(.horizontal)
                        .padding(.vertical, SpaceXTheme.spacingSM)
                    }
                    
                    // Sound grid
                    ScrollView {
                        LazyVGrid(
                            columns: [
                                GridItem(.flexible()),
                                GridItem(.flexible())
                            ],
                            spacing: SpaceXTheme.spacingMD
                        ) {
                            ForEach(librarySounds.filter { $0.category == selectedCategory }) { sound in
                                LibrarySoundCard(
                                    sound: sound,
                                    isDownloaded: downloadedSounds.contains(sound.id),
                                    isPlaying: selectedSound?.id == sound.id && isPlaying
                                ) {
                                    playSound(sound)
                                } downloadAction: {
                                    downloadSound(sound)
                                }
                            }
                        }
                        .padding()
                    }
                    
                    // Transfer button
                    VStack(spacing: SpaceXTheme.spacingSM) {
                        SpaceXPrimaryButton(
                            title: "How to Transfer to USB",
                            icon: "externaldrive.fill",
                            action: { showingTransferInstructions = true }
                        )
                        
                        Text("Learn how to move sounds from iPhone → USB → Tesla")
                            .font(SpaceXTheme.fontCaption)
                            .foregroundColor(SpaceXTheme.textSecondary)
                    }
                    .padding()
                    .background(SpaceXTheme.surface)
                }
            }
            .navigationTitle("Quickstart Library")
            .sheet(isPresented: $showingTransferInstructions) {
                TransferInstructionsView()
            }
        }
    }
    
    private func playSound(_ sound: LibrarySound) {
        if selectedSound?.id == sound.id && isPlaying {
            // Stop playing
            isPlaying = false
            selectedSound = nil
        } else {
            // Play new sound
            selectedSound = sound
            isPlaying = true
            // In production, would actually play the audio file
            // For prototype, simulate playback
            DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
                isPlaying = false
            }
        }
    }
    
    private func downloadSound(_ sound: LibrarySound) {
        // Simulate download
        withAnimation {
            downloadedSounds.insert(sound.id)
        }
    }
    
    // Sample library data
    var librarySounds: [LibrarySound] {
        [
            // Featured
            LibrarySound(id: UUID(), name: "Cyber Horn", category: .featured, duration: "0:02", color: .cyan),
            LibrarySound(id: UUID(), name: "Tesla Whoosh", category: .featured, duration: "0:01", color: .blue),
            LibrarySound(id: UUID(), name: "Space Chime", category: .featured, duration: "0:03", color: .purple),
            LibrarySound(id: UUID(), name: "Star Trek Door", category: .featured, duration: "0:02", color: .orange),
            
            // Sci-Fi
            LibrarySound(id: UUID(), name: "Laser Lock", category: .sciFi, duration: "0:01", color: .green),
            LibrarySound(id: UUID(), name: "Alien Beacon", category: .sciFi, duration: "0:04", color: .pink),
            LibrarySound(id: UUID(), name: "Warp Engage", category: .sciFi, duration: "0:02", color: .blue),
            LibrarySound(id: UUID(), name: "Robot Ding", category: .sciFi, duration: "0:01", color: .gray),
            
            // Nature
            LibrarySound(id: UUID(), name: "Bird Chirp", category: .nature, duration: "0:02", color: .green),
            LibrarySound(id: UUID(), name: "Water Drop", category: .nature, duration: "0:01", color: .cyan),
            LibrarySound(id: UUID(), name: "Thunder Clap", category: .nature, duration: "0:03", color: .gray),
            LibrarySound(id: UUID(), name: "Wind Chimes", category: .nature, duration: "0:04", color: .yellow),
            
            // Musical
            LibrarySound(id: UUID(), name: "Piano Pluck", category: .musical, duration: "0:02", color: .purple),
            LibrarySound(id: UUID(), name: "Guitar Strum", category: .musical, duration: "0:03", color: .orange),
            LibrarySound(id: UUID(), name: "Bell Ring", category: .musical, duration: "0:02", color: .yellow),
            LibrarySound(id: UUID(), name: "Synth Pop", category: .musical, duration: "0:02", color: .pink),
            
            // Meme
            LibrarySound(id: UUID(), name: "Air Horn", category: .meme, duration: "0:02", color: .red),
            LibrarySound(id: UUID(), name: "Ding Dong", category: .meme, duration: "0:02", color: .yellow),
            LibrarySound(id: UUID(), name: "Bruh", category: .meme, duration: "0:01", color: .brown),
            LibrarySound(id: UUID(), name: "Wow", category: .meme, duration: "0:01", color: .blue),
        ]
    }
}

struct LibrarySound: Identifiable {
    let id: UUID
    let name: String
    let category: QuickstartLibraryView.SoundCategory
    let duration: String
    let color: Color
}

struct CategoryButton: View {
    let title: String
    let icon: String
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: 4) {
                Image(systemName: icon)
                Text(title)
            }
            .font(SpaceXTheme.fontBody)
            .foregroundColor(isSelected ? .black : .white)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(isSelected ? SpaceXTheme.accent : SpaceXTheme.surface)
            .cornerRadius(SpaceXTheme.cornerRadiusSmall)
        }
    }
}

struct LibrarySoundCard: View {
    let sound: LibrarySound
    let isDownloaded: Bool
    let isPlaying: Bool
    let playAction: () -> Void
    let downloadAction: () -> Void
    
    var body: some View {
        VStack(spacing: SpaceXTheme.spacingSM) {
            // Sound icon/visual
            ZStack {
                RoundedRectangle(cornerRadius: SpaceXTheme.cornerRadiusMedium)
                    .fill(sound.color.opacity(0.2))
                    .aspectRatio(1, contentMode: .fit)
                
                Image(systemName: isPlaying ? "waveform" : "speaker.wave.2.fill")
                    .font(.system(size: 32))
                    .foregroundColor(sound.color)
                    .symbolEffect(.variableColor, isActive: isPlaying)
            }
            
            // Info
            VStack(alignment: .leading, spacing: 2) {
                Text(sound.name)
                    .font(SpaceXTheme.fontBody)
                    .foregroundColor(.white)
                    .lineLimit(1)
                
                Text(sound.duration)
                    .font(SpaceXTheme.fontCaption)
                    .foregroundColor(SpaceXTheme.textSecondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            
            // Actions
            HStack(spacing: SpaceXTheme.spacingSM) {
                Button(action: playAction) {
                    Image(systemName: isPlaying ? "stop.fill" : "play.fill")
                        .font(.system(size: 14))
                        .foregroundColor(.white)
                        .frame(width: 36, height: 36)
                        .background(SpaceXTheme.accent)
                        .clipShape(Circle())
                }
                
                Button(action: downloadAction) {
                    Image(systemName: isDownloaded ? "checkmark" : "arrow.down")
                        .font(.system(size: 14))
                        .foregroundColor(isDownloaded ? SpaceXTheme.success : .white)
                        .frame(width: 36, height: 36)
                        .background(isDownloaded ? SpaceXTheme.success.opacity(0.2) : SpaceXTheme.surface)
                        .clipShape(Circle())
                }
                .disabled(isDownloaded)
            }
        }
        .padding()
        .spacexCard()
    }
}

struct TransferInstructionsView: View {
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationView {
            ZStack {
                SpaceXTheme.background.ignoresSafeArea()
                
                ScrollView {
                    VStack(alignment: .leading, spacing: SpaceXTheme.spacingLG) {
                        // Header
                        VStack(alignment: .center, spacing: SpaceXTheme.spacingSM) {
                            Image(systemName: "iphone.gen3.radiowaves.left.and.right")
                                .font(.system(size: 60))
                                .foregroundColor(SpaceXTheme.accent)
                                .spacexGlow()
                            
                            Text("iPhone → USB → Tesla")
                                .font(SpaceXTheme.fontTitle)
                                .foregroundColor(.white)
                            
                            Text("Three simple steps to get your sounds in the car")
                                .font(SpaceXTheme.fontBody)
                                .foregroundColor(SpaceXTheme.textSecondary)
                                .multilineTextAlignment(.center)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.top)
                        
                        // Step 1: Download to iPhone
                        InstructionCard(
                            number: 1,
                            title: "Download Sounds to iPhone",
                            icon: "arrow.down.circle.fill",
                            instructions: [
                                "Browse the Quickstart Library above",
                                "Tap the download button (↓) on any sound",
                                "Sounds are saved to ChimeKit's Documents folder",
                                "You can also import your own audio files"
                            ]
                        )
                        
                        // Step 2: Prepare USB
                        InstructionCard(
                            number: 2,
                            title: "Prepare Your USB Drive",
                            icon: "externaldrive.fill",
                            instructions: [
                                "Format USB as exFAT or FAT32 (not NTFS)",
                                "Create a folder named 'Boombox' at the root",
                                "Use the Tesla-provided USB-C to USB adapter if needed",
                                "Or use any USB-C hub with USB-A ports"
                            ],
                            note: "💡 The Tesla USB that came with your car works perfectly! Just create the Boombox folder on it.",
                            noteType: .tip
                        )
                        
                        // Step 3: Transfer
                        InstructionCard(
                            number: 3,
                            title: "Transfer Files (Two Methods)",
                            icon: "arrow.left.arrow.right",
                            instructions: [],
                            customContent: AnyView(
                                VStack(alignment: .leading, spacing: SpaceXTheme.spacingMD) {
                                    // Method A
                                    VStack(alignment: .leading, spacing: SpaceXTheme.spacingSM) {
                                        Label("Method A: Direct USB to iPhone", systemImage: "1.circle.fill")
                                            .font(SpaceXTheme.fontBody)
                                            .foregroundColor(SpaceXTheme.accent)
                                        
                                        VStack(alignment: .leading, spacing: 4) {
                                            Text("• Plug USB into iPhone using adapter")
                                            Text("• In ChimeKit, tap Export → Save to Files")
                                            Text("• Select your USB drive → Boombox folder")
                                            Text("• Tap Save")
                                        }
                                        .font(SpaceXTheme.fontCaption)
                                        .foregroundColor(SpaceXTheme.textSecondary)
                                    }
                                    
                                    Divider()
                                        .background(SpaceXTheme.textSecondary.opacity(0.3))
                                    
                                    // Method B
                                    VStack(alignment: .leading, spacing: SpaceXTheme.spacingSM) {
                                        Label("Method B: Via Mac/PC", systemImage: "2.circle.fill")
                                            .font(SpaceXTheme.fontBody)
                                            .foregroundColor(SpaceXTheme.accent)
                                        
                                        VStack(alignment: .leading, spacing: 4) {
                                            Text("• AirDrop or email files to your computer")
                                            Text("• Copy files to USB's Boombox folder")
                                            Text("• Eject USB properly")
                                        }
                                        .font(SpaceXTheme.fontCaption)
                                        .foregroundColor(SpaceXTheme.textSecondary)
                                    }
                                }
                            )
                        )
                        
                        // Adapter info
                        VStack(alignment: .leading, spacing: SpaceXTheme.spacingSM) {
                            Text("📦 Recommended Adapters")
                                .font(SpaceXTheme.fontHeadline)
                                .foregroundColor(.white)
                            
                            VStack(alignment: .leading, spacing: SpaceXTheme.spacingSM) {
                                AdapterRow(
                                    name: "Apple USB-C to USB Adapter",
                                    price: "$19",
                                    note: "Official, compact, reliable"
                                )
                                
                                AdapterRow(
                                    name: "Anker USB-C Hub (4-in-1)",
                                    price: "$25-35",
                                    note: "Multiple USB ports + charging"
                                )
                                
                                AdapterRow(
                                    name: "Tesla USB (included with car)",
                                    price: "Free",
                                    note: "Already have it! Just add the Boombox folder"
                                )
                            }
                        }
                        .padding()
                        .spacexCard()
                        
                        // Final step
                        VStack(alignment: .center, spacing: SpaceXTheme.spacingSM) {
                            Image(systemName: "car.fill")
                                .font(.system(size: 40))
                                .foregroundColor(SpaceXTheme.accent)
                            
                            Text("Ready for Tesla!")
                                .font(SpaceXTheme.fontHeadline)
                                .foregroundColor(.white)
                            
                            Text("Plug the USB into your Tesla, open Toybox → Boombox, and enjoy your custom sounds!")
                                .font(SpaceXTheme.fontBody)
                                .foregroundColor(SpaceXTheme.textSecondary)
                                .multilineTextAlignment(.center)
                        }
                        .padding()
                        .frame(maxWidth: .infinity)
                    }
                    .padding()
                }
            }
            .navigationTitle("Transfer Guide")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                    .foregroundColor(SpaceXTheme.accent)
                }
            }
        }
    }
}

struct InstructionCard: View {
    let number: Int
    let title: String
    let icon: String
    let instructions: [String]
    var note: String? = nil
    var noteType: NoteType = .none
    var customContent: AnyView? = nil
    
    enum NoteType {
        case none
        case tip
        case warning
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: SpaceXTheme.spacingMD) {
            // Header
            HStack(spacing: SpaceXTheme.spacingSM) {
                Image(systemName: icon)
                    .font(.title2)
                    .foregroundColor(SpaceXTheme.accent)
                
                Text(title)
                    .font(SpaceXTheme.fontHeadline)
                    .foregroundColor(.white)
                
                Spacer()
                
                Text("\(number)")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(.white)
                    .frame(width: 28, height: 28)
                    .background(SpaceXTheme.accent)
                    .clipShape(Circle())
            }
            
            // Instructions or custom content
            if let custom = customContent {
                custom
            } else {
                VStack(alignment: .leading, spacing: SpaceXTheme.spacingSM) {
                    ForEach(instructions, id: \.self) { instruction in
                        HStack(alignment: .top, spacing: SpaceXTheme.spacingSM) {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundColor(SpaceXTheme.success)
                                .font(.caption)
                            
                            Text(instruction)
                                .font(SpaceXTheme.fontBody)
                                .foregroundColor(SpaceXTheme.textSecondary)
                        }
                    }
                }
            }
            
            // Note if present
            if let note = note {
                HStack(spacing: SpaceXTheme.spacingSM) {
                    Image(systemName: noteType == .tip ? "lightbulb.fill" : "exclamationmark.triangle.fill")
                        .foregroundColor(noteType == .tip ? SpaceXTheme.accent : SpaceXTheme.warning)
                    
                    Text(note)
                        .font(SpaceXTheme.fontCaption)
                        .foregroundColor(noteType == .tip ? SpaceXTheme.accent : SpaceXTheme.warning)
                }
                .padding()
                .background(
                    (noteType == .tip ? SpaceXTheme.accent : SpaceXTheme.warning)
                        .opacity(0.1)
                )
                .cornerRadius(SpaceXTheme.cornerRadiusSmall)
            }
        }
        .padding()
        .spacexCard()
    }
}

struct AdapterRow: View {
    let name: String
    let price: String
    let note: String
    
    var body: some View {
        HStack(spacing: SpaceXTheme.spacingSM) {
            VStack(alignment: .leading, spacing: 2) {
                Text(name)
                    .font(SpaceXTheme.fontBody)
                    .foregroundColor(.white)
                
                Text(note)
                    .font(SpaceXTheme.fontCaption)
                    .foregroundColor(SpaceXTheme.textSecondary)
            }
            
            Spacer()
            
            Text(price)
                .font(SpaceXTheme.fontBody)
                .foregroundColor(SpaceXTheme.accent)
        }
        .padding(.vertical, 4)
    }
}

struct QuickstartLibraryView_Previews: PreviewProvider {
    static var previews: some View {
        QuickstartLibraryView()
    }
}
