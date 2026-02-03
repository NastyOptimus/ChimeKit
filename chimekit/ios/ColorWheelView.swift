import SwiftUI

struct ColorWheelView: View {
    @Binding var selectedColor: Color
    @State private var hue: Double = 0.5
    @State private var saturation: Double = 1.0
    @State private var brightness: Double = 1.0
    
    var body: some View {
        VStack(spacing: SpaceXTheme.spacingLG) {
            // Color preview
            RoundedRectangle(cornerRadius: SpaceXTheme.cornerRadiusMedium)
                .fill(selectedColor)
                .frame(height: 80)
                .overlay(
                    RoundedRectangle(cornerRadius: SpaceXTheme.cornerRadiusMedium)
                        .stroke(Color.white.opacity(0.2), lineWidth: 1)
                )
                .shadow(color: selectedColor.opacity(0.5), radius: 20)
            
            // Hue wheel
            GeometryReader { geometry in
                let size = min(geometry.size.width, geometry.size.height)
                let radius = size / 2
                
                ZStack {
                    // Hue wheel
                    Canvas { context, size in
                        let center = CGPoint(x: size.width / 2, y: size.height / 2)
                        let wheelRadius = min(size.width, size.height) / 2 - 20
                        
                        for angle in stride(from: 0.0, to: 360.0, by: 1.0) {
                            let radian = angle * .pi / 180
                            let nextRadian = (angle + 1) * .pi / 180
                            
                            let path = Path { p in
                                p.move(to: center)
                                p.addArc(
                                    center: center,
                                    radius: wheelRadius,
                                    startAngle: .degrees(angle),
                                    endAngle: .degrees(angle + 1),
                                    clockwise: false
                                )
                                p.closeSubpath()
                            }
                            
                            let color = Color(hue: angle / 360, saturation: saturation, brightness: brightness)
                            context.fill(path, with: .color(color))
                        }
                    }
                    .aspectRatio(1, contentMode: .fit)
                    
                    // Selection indicator
                    let indicatorAngle = hue * 360 * .pi / 180
                    let indicatorX = radius + (radius - 20) * cos(indicatorAngle)
                    let indicatorY = radius + (radius - 20) * sin(indicatorAngle)
                    
                    Circle()
                        .fill(Color.white)
                        .frame(width: 24, height: 24)
                        .overlay(
                            Circle()
                                .stroke(Color.black, lineWidth: 2)
                        )
                        .position(x: indicatorX, y: indicatorY)
                        .shadow(radius: 4)
                }
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { value in
                            let center = CGPoint(x: geometry.size.width / 2, y: geometry.size.height / 2)
                            let dx = value.location.x - center.x
                            let dy = value.location.y - center.y
                            let angle = atan2(dy, dx)
                            hue = ((angle / (2 * .pi)) + 1).truncatingRemainder(dividingBy: 1)
                            updateColor()
                        }
                )
            }
            .frame(height: 250)
            
            // Saturation slider
            VStack(alignment: .leading, spacing: SpaceXTheme.spacingSM) {
                Text("Saturation")
                    .font(SpaceXTheme.fontBody)
                    .foregroundColor(.white)
                
                GeometryReader { geometry in
                    ZStack(alignment: .leading) {
                        // Gradient background
                        LinearGradient(
                            gradient: Gradient(colors: [
                                Color(hue: hue, saturation: 0, brightness: brightness),
                                Color(hue: hue, saturation: 1, brightness: brightness)
                            ]),
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                        .cornerRadius(SpaceXTheme.cornerRadiusSmall)
                        
                        // Slider thumb
                        Circle()
                            .fill(Color.white)
                            .frame(width: 24, height: 24)
                            .shadow(radius: 2)
                            .offset(x: CGFloat(saturation) * (geometry.size.width - 24))
                    }
                    .gesture(
                        DragGesture(minimumDistance: 0)
                            .onChanged { value in
                                saturation = Double(max(0, min(1, value.location.x / geometry.size.width)))
                                updateColor()
                            }
                    )
                }
                .frame(height: 24)
            }
            
            // Brightness slider
            VStack(alignment: .leading, spacing: SpaceXTheme.spacingSM) {
                Text("Brightness")
                    .font(SpaceXTheme.fontBody)
                    .foregroundColor(.white)
                
                GeometryReader { geometry in
                    ZStack(alignment: .leading) {
                        // Gradient background
                        LinearGradient(
                            gradient: Gradient(colors: [
                                Color(hue: hue, saturation: saturation, brightness: 0),
                                Color(hue: hue, saturation: saturation, brightness: 1)
                            ]),
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                        .cornerRadius(SpaceXTheme.cornerRadiusSmall)
                        
                        // Slider thumb
                        Circle()
                            .fill(Color.white)
                            .frame(width: 24, height: 24)
                            .shadow(radius: 2)
                            .offset(x: CGFloat(brightness) * (geometry.size.width - 24))
                    }
                    .gesture(
                        DragGesture(minimumDistance: 0)
                            .onChanged { value in
                                brightness = Double(max(0, min(1, value.location.x / geometry.size.width)))
                                updateColor()
                            }
                    )
                }
                .frame(height: 24)
            }
            
            // Preset colors
            VStack(alignment: .leading, spacing: SpaceXTheme.spacingSM) {
                Text("Presets")
                    .font(SpaceXTheme.fontBody)
                    .foregroundColor(.white)
                
                HStack(spacing: SpaceXTheme.spacingSM) {
                    ForEach(ColorPreset.allCases) { preset in
                        Button(action: {
                            selectedColor = preset.color
                            hue = preset.hue
                            saturation = preset.saturation
                            brightness = preset.brightness
                        }) {
                            Circle()
                                .fill(preset.color)
                                .frame(width: 40, height: 40)
                                .overlay(
                                    Circle()
                                        .stroke(Color.white.opacity(0.5), lineWidth: 2)
                                )
                        }
                    }
                }
            }
        }
        .padding()
        .onAppear {
            // Extract initial HSB from color
            extractHSB(from: selectedColor)
        }
    }
    
    private func updateColor() {
        selectedColor = Color(hue: hue, saturation: saturation, brightness: brightness)
    }
    
    private func extractHSB(from color: Color) {
        // Simplified extraction - in production would use UIColor
        // For now, default to spaceX accent
        hue = 0.58 // Cyan-blue ish
        saturation = 1.0
        brightness = 1.0
    }
}

enum ColorPreset: CaseIterable, Identifiable {
    case teslaRed
    case spaceXBlue
    case cyberOrange
    case marsDust
    case lunarWhite
    case voidBlack
    case nebulaPurple
    case solarGold
    
    var id: Self { self }
    
    var color: Color {
        switch self {
        case .teslaRed: return Color(red: 0.9, green: 0.1, blue: 0.1)
        case .spaceXBlue: return Color(red: 0.0, green: 0.7, blue: 1.0)
        case .cyberOrange: return Color(red: 1.0, green: 0.5, blue: 0.0)
        case .marsDust: return Color(red: 0.8, green: 0.3, blue: 0.1)
        case .lunarWhite: return Color(white: 0.95)
        case .voidBlack: return Color(white: 0.1)
        case .nebulaPurple: return Color(red: 0.6, green: 0.2, blue: 0.9)
        case .solarGold: return Color(red: 1.0, green: 0.8, blue: 0.0)
        }
    }
    
    var hue: Double {
        switch self {
        case .teslaRed: return 0.0
        case .spaceXBlue: return 0.55
        case .cyberOrange: return 0.08
        case .marsDust: return 0.05
        case .lunarWhite: return 0.0
        case .voidBlack: return 0.0
        case .nebulaPurple: return 0.75
        case .solarGold: return 0.15
        }
    }
    
    var saturation: Double {
        switch self {
        case .lunarWhite, .voidBlack: return 0.0
        default: return 1.0
        }
    }
    
    var brightness: Double {
        switch self {
        case .voidBlack: return 0.1
        default: return 1.0
        }
    }
}

struct ColorWheelSheet: View {
    @Binding var isPresented: Bool
    @Binding var selectedColor: Color
    
    var body: some View {
        NavigationView {
            ColorWheelView(selectedColor: $selectedColor)
                .navigationTitle("Choose Color")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .navigationBarTrailing) {
                        Button("Done") {
                            isPresented = false
                        }
                        .foregroundColor(SpaceXTheme.accent)
                    }
                }
                .background(SpaceXTheme.background.ignoresSafeArea())
        }
    }
}

struct ColorWheelView_Previews: PreviewProvider {
    static var previews: some View {
        ColorWheelView(selectedColor: .constant(SpaceXTheme.accent))
            .preferredColorScheme(.dark)
    }
}
