import SwiftUI

// MARK: - SpaceX-inspired Theme

enum SpaceXTheme {
    // Background colors
    static let background = Color.black
    static let surface = Color(white: 0.08)
    static let surfaceElevated = Color(white: 0.12)
    
    // Accent colors (SpaceX uses blue/cyan for interactive elements)
    static let accent = Color(red: 0.2, green: 0.6, blue: 1.0)
    static let accentGlow = Color(red: 0.2, green: 0.6, blue: 1.0).opacity(0.3)
    
    // Text colors
    static let textPrimary = Color.white
    static let textSecondary = Color(white: 0.6)
    static let textMuted = Color(white: 0.4)
    
    // Status colors
    static let success = Color(red: 0.2, green: 0.8, blue: 0.4)
    static let warning = Color(red: 1.0, green: 0.7, blue: 0.2)
    static let error = Color(red: 1.0, green: 0.3, blue: 0.3)
    
    // Typography
    static let fontTitle = Font.system(size: 32, weight: .bold, design: .rounded)
    static let fontHeadline = Font.system(size: 20, weight: .semibold, design: .rounded)
    static let fontBody = Font.system(size: 16, weight: .regular, design: .rounded)
    static let fontCaption = Font.system(size: 12, weight: .medium, design: .rounded)
    static let fontLabel = Font.system(size: 11, weight: .semibold, design: .rounded)
    
    // Spacing
    static let spacingXS: CGFloat = 4
    static let spacingSM: CGFloat = 8
    static let spacingMD: CGFloat = 16
    static let spacingLG: CGFloat = 24
    static let spacingXL: CGFloat = 32
    
    // Corner radius
    static let cornerRadius: CGFloat = 12
    static let cornerRadiusSmall: CGFloat = 8
}

// MARK: - View Modifiers

struct SpaceXCardStyle: ViewModifier {
    func body(content: Content) -> some View {
        content
            .background(SpaceXTheme.surface)
            .cornerRadius(SpaceXTheme.cornerRadius)
            .overlay(
                RoundedRectangle(cornerRadius: SpaceXTheme.cornerRadius)
                    .stroke(Color.white.opacity(0.08), lineWidth: 1)
            )
    }
}

struct SpaceXButtonStyle: ButtonStyle {
    var isPrimary: Bool = true
    var isDestructive: Bool = false
    
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 16, weight: .semibold, design: .rounded))
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, SpaceXTheme.spacingMD)
            .background(
                Group {
                    if isDestructive {
                        SpaceXTheme.error.opacity(configuration.isPressed ? 0.7 : 1)
                    } else if isPrimary {
                        SpaceXTheme.accent.opacity(configuration.isPressed ? 0.7 : 1)
                    } else {
                        SpaceXTheme.surfaceElevated.opacity(configuration.isPressed ? 0.8 : 1)
                    }
                }
            )
            .cornerRadius(SpaceXTheme.cornerRadiusSmall)
            .overlay(
                Group {
                    if isPrimary {
                        RoundedRectangle(cornerRadius: SpaceXTheme.cornerRadiusSmall)
                            .stroke(SpaceXTheme.accent.opacity(0.5), lineWidth: 1)
                    }
                }
            )
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
    }
}

struct SpaceXGlow: ViewModifier {
    func body(content: Content) -> some View {
        content
            .shadow(color: SpaceXTheme.accentGlow, radius: 20, x: 0, y: 0)
    }
}

// MARK: - Extensions

extension View {
    func spacexCard() -> some View {
        modifier(SpaceXCardStyle())
    }
    
    func spacexGlow() -> some View {
        modifier(SpaceXGlow())
    }
}

// MARK: - Components

struct SpaceXLabel: View {
    let text: String
    var icon: String? = nil
    
    var body: some View {
        HStack(spacing: SpaceXTheme.spacingXS) {
            if let icon = icon {
                Image(systemName: icon)
                    .font(.system(size: 10, weight: .bold))
            }
            Text(text.uppercased())
                .font(SpaceXTheme.fontLabel)
                .tracking(1)
        }
        .foregroundColor(SpaceXTheme.textMuted)
    }
}

struct SpaceXValue: View {
    let value: String
    let unit: String?
    
    var body: some View {
        HStack(alignment: .lastTextBaseline, spacing: SpaceXTheme.spacingXS) {
            Text(value)
                .font(.system(size: 28, weight: .bold, design: .rounded))
                .foregroundColor(SpaceXTheme.textPrimary)
            
            if let unit = unit {
                Text(unit)
                    .font(SpaceXTheme.fontCaption)
                    .foregroundColor(SpaceXTheme.textSecondary)
            }
        }
    }
}

struct SpaceXStepIndicator: View {
    let step: Int
    let totalSteps: Int
    let labels: [String]
    
    var body: some View {
        VStack(spacing: SpaceXTheme.spacingSM) {
            HStack(spacing: 0) {
                ForEach(0..<totalSteps, id: \.self) { index in
                    Circle()
                        .fill(index < step ? SpaceXTheme.accent : Color.white.opacity(0.1))
                        .frame(width: 8, height: 8)
                    
                    if index < totalSteps - 1 {
                        Rectangle()
                            .fill(index < step - 1 ? SpaceXTheme.accent : Color.white.opacity(0.1))
                            .frame(height: 1)
                    }
                }
            }
            
            if step <= labels.count {
                Text(labels[step - 1])
                    .font(SpaceXTheme.fontCaption)
                    .foregroundColor(SpaceXTheme.accent)
            }
        }
    }
}

struct SpaceXPrimaryButton: View {
    let title: String
    let icon: String?
    let action: () -> Void
    var isEnabled: Bool = true
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: SpaceXTheme.spacingSM) {
                if let icon = icon {
                    Image(systemName: icon)
                }
                Text(title)
            }
        }
        .buttonStyle(SpaceXButtonStyle(isPrimary: true))
        .disabled(!isEnabled)
        .opacity(isEnabled ? 1 : 0.5)
    }
}

struct SpaceXSecondaryButton: View {
    let title: String
    let icon: String?
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: SpaceXTheme.spacingSM) {
                if let icon = icon {
                    Image(systemName: icon)
                }
                Text(title)
            }
        }
        .buttonStyle(SpaceXButtonStyle(isPrimary: false))
    }
}
