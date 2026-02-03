import SwiftUI

struct TeslaGuideView: View {
    @Binding var isPresented: Bool
    @State private var selectedTab = 0
    
    var body: some View {
        NavigationView {
            ZStack {
                SpaceXTheme.background.ignoresSafeArea()
                
                VStack(spacing: 0) {
                    // Tab selector
                    Picker("Guide", selection: $selectedTab) {
                        Text("USB Setup").tag(0)
                        Text("In-Car").tag(1)
                        Text("Tips").tag(2)
                    }
                    .pickerStyle(SegmentedPickerStyle())
                    .padding()
                    
                    // Content
                    TabView(selection: $selectedTab) {
                        USBSetupGuide()
                            .tag(0)
                        
                        InCarGuide()
                            .tag(1)
                        
                        TipsGuide()
                            .tag(2)
                    }
                    .tabViewStyle(PageTabViewStyle(indexDisplayMode: .never))
                }
            }
            .navigationTitle("Tesla Installation Guide")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        isPresented = false
                    }
                    .foregroundColor(SpaceXTheme.accent)
                }
            }
        }
    }
}

// MARK: - USB Setup Guide

struct USBSetupGuide: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: SpaceXTheme.spacingLG) {
                // Header
                VStack(alignment: .center, spacing: SpaceXTheme.spacingSM) {
                    Image(systemName: "externaldrive.fill")
                        .font(.system(size: 60))
                        .foregroundColor(SpaceXTheme.accent)
                        .spacexGlow()
                    
                    Text("Prepare Your USB Drive")
                        .font(SpaceXTheme.fontTitle)
                        .foregroundColor(.white)
                }
                .frame(maxWidth: .infinity)
                .padding(.top)
                
                // Step 1
                GuideStep(number: 1, title: "Format the Drive") {
                    VStack(alignment: .leading, spacing: SpaceXTheme.spacingSM) {
                        Text("Your USB drive must be formatted as:")
                            .foregroundColor(SpaceXTheme.textSecondary)
                        
                        HStack {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundColor(SpaceXTheme.success)
                            Text("exFAT (recommended)")
                                .foregroundColor(.white)
                        }
                        
                        HStack {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundColor(SpaceXTheme.success)
                            Text("FAT32 (also works)")
                                .foregroundColor(.white)
                        }
                        
                        HStack {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundColor(SpaceXTheme.error)
                            Text("NTFS (will NOT work)")
                                .foregroundColor(SpaceXTheme.textSecondary)
                        }
                        
                        Text("On Mac: Use Disk Utility → Erase → exFAT")
                            .font(SpaceXTheme.fontCaption)
                            .foregroundColor(SpaceXTheme.textSecondary)
                            .padding(.top, 4)
                    }
                }
                
                // Step 2
                GuideStep(number: 2, title: "Create Boombox Folder") {
                    VStack(alignment: .leading, spacing: SpaceXTheme.spacingSM) {
                        Text("At the ROOT of your USB drive, create a folder named exactly:")
                            .foregroundColor(SpaceXTheme.textSecondary)
                        
                        Text("Boombox")
                            .font(.system(.title2, design: .monospaced))
                            .foregroundColor(SpaceXTheme.accent)
                            .padding(.vertical, 8)
                            .padding(.horizontal, 16)
                            .background(SpaceXTheme.surface)
                            .cornerRadius(SpaceXTheme.cornerRadiusSmall)
                        
                        HStack(spacing: 4) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundColor(SpaceXTheme.warning)
                            Text("Must be at root level, not inside other folders")
                                .font(SpaceXTheme.fontCaption)
                                .foregroundColor(SpaceXTheme.warning)
                        }
                    }
                }
                
                // Step 3
                GuideStep(number: 3, title: "Copy Your Sounds") {
                    VStack(alignment: .leading, spacing: SpaceXTheme.spacingSM) {
                        Text("Export your sounds from ChimeKit and save them to the Boombox folder.")
                            .foregroundColor(SpaceXTheme.textSecondary)
                        
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Supported formats:")
                                .font(SpaceXTheme.fontCaption)
                                .foregroundColor(SpaceXTheme.textSecondary)
                            Text("• .m4a (AAC) - exported by ChimeKit")
                                .font(SpaceXTheme.fontCaption)
                                .foregroundColor(.white)
                            Text("• .wav - uncompressed audio")
                                .font(SpaceXTheme.fontCaption)
                                .foregroundColor(.white)
                            Text("• .mp3 - common audio format")
                                .font(SpaceXTheme.fontCaption)
                                .foregroundColor(.white)
                        }
                        
                        HStack(spacing: 4) {
                            Image(systemName: "info.circle.fill")
                                .foregroundColor(SpaceXTheme.accent)
                            Text("Only first 5 sounds alphabetically will appear in car")
                                .font(SpaceXTheme.fontCaption)
                                .foregroundColor(SpaceXTheme.accent)
                        }
                        .padding(.top, 4)
                    }
                }
                
                // Important note
                HStack(spacing: SpaceXTheme.spacingSM) {
                    Image(systemName: "exclamationmark.octagon.fill")
                        .foregroundColor(SpaceXTheme.warning)
                        .font(.title3)
                    
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Important Limitation")
                            .font(SpaceXTheme.fontBody)
                            .foregroundColor(SpaceXTheme.warning)
                        Text("The Boombox folder cannot be shared with Dashcam/Sentry recordings. If you use the same USB drive for Dashcam, your sounds won't work.")
                            .font(SpaceXTheme.fontCaption)
                            .foregroundColor(SpaceXTheme.textSecondary)
                    }
                }
                .padding()
                .background(SpaceXTheme.warning.opacity(0.1))
                .cornerRadius(SpaceXTheme.cornerRadiusMedium)
                .overlay(
                    RoundedRectangle(cornerRadius: SpaceXTheme.cornerRadiusMedium)
                        .stroke(SpaceXTheme.warning.opacity(0.3), lineWidth: 1)
                )
            }
            .padding()
        }
    }
}

// MARK: - In-Car Guide

struct InCarGuide: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: SpaceXTheme.spacingLG) {
                // Header
                VStack(alignment: .center, spacing: SpaceXTheme.spacingSM) {
                    Image(systemName: "car.fill")
                        .font(.system(size: 60))
                        .foregroundColor(SpaceXTheme.accent)
                        .spacexGlow()
                    
                    Text("Set Up in Your Tesla")
                        .font(SpaceXTheme.fontTitle)
                        .foregroundColor(.white)
                }
                .frame(maxWidth: .infinity)
                .padding(.top)
                
                // Step 1
                GuideStep(number: 1, title: "Plug in USB") {
                    VStack(alignment: .leading, spacing: SpaceXTheme.spacingSM) {
                        Text("Insert your USB drive into one of these ports:")
                            .foregroundColor(SpaceXTheme.textSecondary)
                        
                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundColor(SpaceXTheme.success)
                                Text("Front USB ports (center console)")
                                    .foregroundColor(.white)
                            }
                            HStack {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundColor(SpaceXTheme.success)
                                Text("Glovebox USB port (if equipped)")
                                    .foregroundColor(.white)
                            }
                        }
                        
                        Text("Note: Some newer models have USB-C only. Use an adapter if needed.")
                            .font(SpaceXTheme.fontCaption)
                            .foregroundColor(SpaceXTheme.textSecondary)
                            .padding(.top, 4)
                    }
                }
                
                // Step 2
                GuideStep(number: 2, title: "Open Toybox") {
                    VStack(alignment: .leading, spacing: SpaceXTheme.spacingSM) {
                        Text("On your Tesla's touchscreen:")
                            .foregroundColor(SpaceXTheme.textSecondary)
                        
                        HStack(spacing: SpaceXTheme.spacingSM) {
                            Image(systemName: "1.circle.fill")
                                .foregroundColor(SpaceXTheme.accent)
                            Text("Tap the 'Toybox' icon (looks like a toy box)")
                                .foregroundColor(.white)
                        }
                        
                        Text("Location: Bottom app launcher or Entertainment menu")
                            .font(SpaceXTheme.fontCaption)
                            .foregroundColor(SpaceXTheme.textSecondary)
                            .padding(.leading, 28)
                    }
                }
                
                // Step 3
                GuideStep(number: 3, title: "Select Boombox") {
                    VStack(alignment: .leading, spacing: SpaceXTheme.spacingSM) {
                        Text("Inside Toybox:")
                            .foregroundColor(SpaceXTheme.textSecondary)
                        
                        HStack(spacing: SpaceXTheme.spacingSM) {
                            Image(systemName: "1.circle.fill")
                                .foregroundColor(SpaceXTheme.accent)
                            Text("Tap 'Boombox'")
                                .foregroundColor(.white)
                        }
                        
                        HStack(spacing: SpaceXTheme.spacingSM) {
                            Image(systemName: "2.circle.fill")
                                .foregroundColor(SpaceXTheme.accent)
                            Text("Tap 'Megaphone' or 'Drive Sound'")
                                .foregroundColor(.white)
                        }
                        
                        HStack(spacing: SpaceXTheme.spacingSM) {
                            Image(systemName: "3.circle.fill")
                                .foregroundColor(SpaceXTheme.accent)
                            Text("Select your custom sound from USB")
                                .foregroundColor(.white)
                        }
                    }
                }
                
                // Step 4
                GuideStep(number: 4, title: "Set Lock Sound (Optional)") {
                    VStack(alignment: .leading, spacing: SpaceXTheme.spacingSM) {
                        Text("To set your sound as the lock/unlock chime:")
                            .foregroundColor(SpaceXTheme.textSecondary)
                        
                        HStack(spacing: SpaceXTheme.spacingSM) {
                            Image(systemName: "1.circle.fill")
                                .foregroundColor(SpaceXTheme.accent)
                            Text("In Boombox, tap 'Lock Sound'")
                                .foregroundColor(.white)
                        }
                        
                        HStack(spacing: SpaceXTheme.spacingSM) {
                            Image(systemName: "2.circle.fill")
                                .foregroundColor(SpaceXTheme.accent)
                            Text("Choose your custom sound from USB")
                                .foregroundColor(.white)
                        }
                        
                        Text("Now your Tesla will play this sound when locking/unlocking!")
                            .font(SpaceXTheme.fontCaption)
                            .foregroundColor(SpaceXTheme.success)
                            .padding(.top, 4)
                    }
                }
                
                // Pedestrian Warning note
                HStack(spacing: SpaceXTheme.spacingSM) {
                    Image(systemName: "info.circle.fill")
                        .foregroundColor(SpaceXTheme.accent)
                        .font(.title3)
                    
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Pedestrian Warning Required")
                            .font(SpaceXTheme.fontBody)
                            .foregroundColor(SpaceXTheme.accent)
                        Text("Boombox only works on Teslas with Pedestrian Warning System (PWS). All Model 3/Y and newer S/X have this.")
                            .font(SpaceXTheme.fontCaption)
                            .foregroundColor(SpaceXTheme.textSecondary)
                    }
                }
                .padding()
                .background(SpaceXTheme.accent.opacity(0.1))
                .cornerRadius(SpaceXTheme.cornerRadiusMedium)
                .overlay(
                    RoundedRectangle(cornerRadius: SpaceXTheme.cornerRadiusMedium)
                        .stroke(SpaceXTheme.accent.opacity(0.3), lineWidth: 1)
                )
            }
            .padding()
        }
    }
}

// MARK: - Tips Guide

struct TipsGuide: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: SpaceXTheme.spacingLG) {
                // Header
                VStack(alignment: .center, spacing: SpaceXTheme.spacingSM) {
                    Image(systemName: "lightbulb.fill")
                        .font(.system(size: 60))
                        .foregroundColor(SpaceXTheme.accent)
                        .spacexGlow()
                    
                    Text("Pro Tips")
                        .font(SpaceXTheme.fontTitle)
                        .foregroundColor(.white)
                }
                .frame(maxWidth: .infinity)
                .padding(.top)
                
                // Tips
                TipCard(
                    icon: "textformat.abc",
                    title: "Alphabetical Order",
                    description: "Tesla only shows the first 5 sounds alphabetically. Name your favorites with numbers: 01_my_sound, 02_another, etc."
                )
                
                TipCard(
                    icon: "scissors",
                    title: "Keep It Short",
                    description: "Lock sounds should be under 2 seconds. Horn sounds can be up to 5 seconds. Longer files will be truncated."
                )
                
                TipCard(
                    icon: "waveform",
                    title: "Normalization Helps",
                    description: "Enable Auto-Normalize in ChimeKit to ensure consistent volume. Tesla's amp can be quiet with some files."
                )
                
                TipCard(
                    icon: "exclamationmark.triangle",
                    title: "Dashcam Conflict",
                    description: "If your sounds aren't appearing, check if the USB is also being used for Dashcam. Tesla can't do both simultaneously."
                )
                
                TipCard(
                    icon: "music.note",
                    title: "File Naming",
                    description: "Use only lowercase letters, numbers, hyphens, underscores, and periods. No spaces or special characters!"
                )
                
                TipCard(
                    icon: "speaker.wave.3",
                    title: "Volume Control",
                    description: "Use the Loudness Boost in ChimeKit if your sound is too quiet in the car. 'Loudest' adds +12dB."
                )
                
                // Disclaimer
                VStack(spacing: SpaceXTheme.spacingSM) {
                    Text("⚠️ Legal Disclaimer")
                        .font(SpaceXTheme.fontHeadline)
                        .foregroundColor(SpaceXTheme.warning)
                    
                    Text("Check your local laws before using custom horn sounds. Some jurisdictions restrict horn modifications. Use responsibly!")
                        .font(SpaceXTheme.fontCaption)
                        .foregroundColor(SpaceXTheme.textSecondary)
                        .multilineTextAlignment(.center)
                }
                .padding()
                .background(SpaceXTheme.surface)
                .cornerRadius(SpaceXTheme.cornerRadiusMedium)
            }
            .padding()
        }
    }
}

// MARK: - Helper Views

struct GuideStep<Content: View>: View {
    let number: Int
    let title: String
    @ViewBuilder let content: Content
    
    var body: some View {
        VStack(alignment: .leading, spacing: SpaceXTheme.spacingSM) {
            HStack(spacing: SpaceXTheme.spacingSM) {
                Text("\(number)")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(.white)
                    .frame(width: 32, height: 32)
                    .background(SpaceXTheme.accent)
                    .clipShape(Circle())
                
                Text(title)
                    .font(SpaceXTheme.fontHeadline)
                    .foregroundColor(.white)
            }
            
            content
                .padding(.leading, 40)
        }
        .padding()
        .spacexCard()
    }
}

struct TipCard: View {
    let icon: String
    let title: String
    let description: String
    
    var body: some View {
        HStack(alignment: .top, spacing: SpaceXTheme.spacingMD) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundColor(SpaceXTheme.accent)
                .frame(width: 32)
            
            VStack(alignment: .leading, spacing: SpaceXTheme.spacingXS) {
                Text(title)
                    .font(SpaceXTheme.fontBody)
                    .foregroundColor(.white)
                
                Text(description)
                    .font(SpaceXTheme.fontCaption)
                    .foregroundColor(SpaceXTheme.textSecondary)
            }
        }
        .padding()
        .spacexCard()
    }
}

// MARK: - Preview

struct TeslaGuideView_Previews: PreviewProvider {
    static var previews: some View {
        TeslaGuideView(isPresented: .constant(true))
    }
}
