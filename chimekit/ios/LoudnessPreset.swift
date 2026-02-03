import Foundation

enum LoudnessPreset: String, CaseIterable, Identifiable {
    case loud
    case louder
    case loudest

    var id: String { rawValue }

    var label: String {
        switch self {
        case .loud: return "Loud"
        case .louder: return "Louder"
        case .loudest: return "Loudest"
        }
    }

    /// Simple gain offsets applied after normalization.
    /// Keep conservative to reduce clipping risk; a limiter stage should cap peaks.
    var gainDb: Double {
        switch self {
        case .loud: return 0
        case .louder: return 3
        case .loudest: return 6
        }
    }
}
