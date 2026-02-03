import SwiftUI
import UniformTypeIdentifiers

struct USBWizardView: View {
    @Binding var isPresented: Bool
    let onExport: () -> Void
    
    @State private var currentStep = 1
    let totalSteps = 4
    
    var body: some View {
        NavigationView {
            ZStack {
                SpaceXTheme.background.ignoresSafeArea()
                
                VStack(spacing: SpaceXTheme.spacingLG) {
                    // Step indicator
                    SpaceXStepIndicator(
                        step: currentStep,
                        totalSteps: totalSteps,
                        labels: [
                            "Prepare USB",
                            "Create Folder",
                            "Copy Files",
                            "Set in Car"
                        ]
                    )
                    .padding(.top)
                    
                    // Step content
                    stepContent
                        .frame(maxHeight: .infinity)
                    
                    // Navigation buttons
                    HStack(spacing: SpaceXTheme.spacingMD) {
                        if currentStep > 1 {
                            SpaceXSecondaryButton(
                                title: "Back",
                                icon: "chevron.left",
                                action: { currentStep -= 1 }
                            )
                        }
                        
                        SpaceXPrimaryButton(
                            title: currentStep < totalSteps ? "Next" : "Done",
                            icon: currentStep < totalSteps ? "chevron.right" : "checkmark",
                            action: {
                                if currentStep < totalSteps {
                                    currentStep += 1
                                } else {
                                    onExport()
                                    isPresented = false
                                }
                            }
                        )
                    }
                }
                .padding()
            }
            .navigationTitle("USB Setup")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Skip") {
                        onExport()
                        isPresented = false
                    }
                    .foregroundColor(SpaceXTheme.textSecondary)
                }
            }
        }
    }
    
    @ViewBuilder
    private var stepContent: some View {
        switch currentStep {
        case 1:
            StepPrepareUSB()
        case 2:
            StepCreateFolder()
        case 3:
            StepCopyFiles()
        case 4:
            StepSetInCar()
        default:
            EmptyView()
        }
    }
}

// MARK: - Step Views

struct StepPrepareUSB: View {
    var body: some View {
        VStack(spacing: SpaceXTheme.spacingLG) {
            Image(systemName: "externaldrive.fill")
                .font(.system(size: 80))
                .foregroundColor(SpaceXTheme.accent)
                .spacexGlow()
            
            VStack(spacing: SpaceXTheme.spacingSM) {
                Text("Format USB Drive")
                    .font(SpaceXTheme.fontHeadline)
                    .foregroundColor(.white)
                
                Text("Use exFAT or FAT32 format. This ensures your Tesla can read the drive.")
                    .font(SpaceXTheme.fontBody)
                    .foregroundColor(SpaceXTheme.textSecondary)
                    .multilineTextAlignment(.center)
            }
            
            VStack(alignment: .leading, spacing: SpaceXTheme.spacingSM) {
                RequirementRow(icon: "checkmark.circle.fill", text: "USB 2.0 or 3.0 drive")
                RequirementRow(icon: "checkmark.circle.fill", text: "At least 1GB free space")
                RequirementRow(icon: "xmark.circle.fill", text: "Not used for Dashcam/Sentry", isNegative: true)
            }
            .padding()
            .spacexCard()
        }
        .padding()
    }
}

struct StepCreateFolder: View {
    var body: some View {
        VStack(spacing: SpaceXTheme.spacingLG) {
            Image(systemName: "folder.fill")
                .font(.system(size: 80))
                .foregroundColor(SpaceXTheme.accent)
                .spacexGlow()
            
            VStack(spacing: SpaceXTheme.spacingSM) {
                Text("Create Boombox Folder")
                    .font(SpaceXTheme.fontHeadline)
                    .foregroundColor(.white)
                
                Text("At the root of your USB drive, create a folder named exactly:")
                    .font(SpaceXTheme.fontBody)
                    .foregroundColor(SpaceXTheme.textSecondary)
                    .multilineTextAlignment(.center)
            }
            
            Text("Boombox")
                .font(.system(size: 24, weight: .bold, design: .monospaced))
                .foregroundColor(SpaceXTheme.accent)
                .padding(.horizontal, SpaceXTheme.spacingLG)
                .padding(.vertical, SpaceXTheme.spacingMD)
                .background(SpaceXTheme.surface)
                .cornerRadius(SpaceXTheme.cornerRadiusSmall)
            
            Text("⚠️ Must be at the root level, not inside other folders")
                .font(SpaceXTheme.fontCaption)
                .foregroundColor(SpaceXTheme.warning)
        }
        .padding()
    }
}

struct StepCopyFiles: View {
    var body: some View {
        VStack(spacing: SpaceXTheme.spacingLG) {
            Image(systemName: "doc.on.doc.fill")
                .font(.system(size: 80))
                .foregroundColor(SpaceXTheme.accent)
                .spacexGlow()
            
            VStack(spacing: SpaceXTheme.spacingSM) {
                Text("Export Your Sound")
                    .font(SpaceXTheme.fontHeadline)
                    .foregroundColor(.white)
                
                Text("We'll open the Files app. Save your sound to the Boombox folder.")
                    .font(SpaceXTheme.fontBody)
                    .foregroundColor(SpaceXTheme.textSecondary)
                    .multilineTextAlignment(.center)
            }
            
            VStack(alignment: .leading, spacing: SpaceXTheme.spacingSM) {
                HStack {
                    Image(systemName: "1.circle.fill")
                        .foregroundColor(SpaceXTheme.accent)
                    Text("Choose your USB drive")
                        .foregroundColor(.white)
                    Spacer()
                }
                HStack {
                    Image(systemName: "2.circle.fill")
                        .foregroundColor(SpaceXTheme.accent)
                    Text("Open the Boombox folder")
                        .foregroundColor(.white)
                    Spacer()
                }
                HStack {
                    Image(systemName: "3.circle.fill")
                        .foregroundColor(SpaceXTheme.accent)
                    Text("Tap Save")
                        .foregroundColor(.white)
                    Spacer()
                }
            }
            .padding()
            .spacexCard()
        }
        .padding()
    }
}

struct StepSetInCar: View {
    var body: some View {
        VStack(spacing: SpaceXTheme.spacingLG) {
            Image(systemName: "car.fill")
                .font(.system(size: 80))
                .foregroundColor(SpaceXTheme.accent)
                .spacexGlow()
            
            VStack(spacing: SpaceXTheme.spacingSM) {
                Text("Set in Your Tesla")
                    .font(SpaceXTheme.fontHeadline)
                    .foregroundColor(.white)
                
                Text("Plug the USB into your Tesla and select your sound:")
                    .font(SpaceXTheme.fontBody)
                    .foregroundColor(SpaceXTheme.textSecondary)
                    .multilineTextAlignment(.center)
            }
            
            VStack(alignment: .leading, spacing: SpaceXTheme.spacingSM) {
                InstructionRow(number: 1, text: "Plug USB into front port or glovebox")
                InstructionRow(number: 2, text: "Tap the Toybox icon")
                InstructionRow(number: 3, text: "Tap Boombox")
                InstructionRow(number: 4, text: "Choose your custom sound")
            }
            .padding()
            .spacexCard()
            
            Text("💡 Only the first 5 sounds (alphabetically) will appear")
                .font(SpaceXTheme.fontCaption)
                .foregroundColor(SpaceXTheme.textSecondary)
        }
        .padding()
    }
}

// MARK: - Helper Views

struct RequirementRow: View {
    let icon: String
    let text: String
    var isNegative: Bool = false
    
    var body: some View {
        HStack(spacing: SpaceXTheme.spacingSM) {
            Image(systemName: icon)
                .foregroundColor(isNegative ? SpaceXTheme.error : SpaceXTheme.success)
            Text(text)
                .font(SpaceXTheme.fontBody)
                .foregroundColor(SpaceXTheme.textSecondary)
            Spacer()
        }
    }
}

struct InstructionRow: View {
    let number: Int
    let text: String
    
    var body: some View {
        HStack(spacing: SpaceXTheme.spacingSM) {
            Text("\(number)")
                .font(.system(size: 14, weight: .bold))
                .foregroundColor(.white)
                .frame(width: 24, height: 24)
                .background(SpaceXTheme.accent)
                .clipShape(Circle())
            
            Text(text)
                .font(SpaceXTheme.fontBody)
                .foregroundColor(.white)
            
            Spacer()
        }
    }
}

#Preview {
    USBWizardView(isPresented: .constant(true), onExport: {})
}
