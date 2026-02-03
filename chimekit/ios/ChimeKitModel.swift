import Foundation
import SwiftUI

final class ChimeKitModel: ObservableObject {
    @Published var clip: ImportedClip?
    @Published var isShowingImporter: Bool = false
    @Published var mode: ChimeMode = .lock
    @Published var loudness: LoudnessPreset = .loud

    func requestImport() {
        isShowingImporter = true
    }

    func load(url: URL) {
        // MVP: store the URL; editor/export pipeline will be implemented in AudioPipeline.
        self.clip = ImportedClip(sourceURL: url)
    }

    var importState: ImportState {
        if clip == nil {
            return .ready
        } else {
            return .replace
        }
    }

    enum ImportState {
        case ready, replace
        var title: String {
            switch self {
            case .ready: return "Import audio"
            case .replace: return "Import a different audio"
            }
        }
    }
}

enum ChimeMode: String, CaseIterable, Identifiable {
    case lock
    case horn

    var id: String { rawValue }

    var label: String {
        switch self {
        case .lock: return "Lock Sound"
        case .horn: return "Boombox / Horn (≤ 5s)"
        }
    }

    var recommendedMaxSeconds: Double {
        switch self {
        case .lock: return 2.0
        case .horn: return 5.0
        }
    }
}

struct ImportedClip {
    let sourceURL: URL

    var displayName: String {
        sourceURL.deletingPathExtension().lastPathComponent
    }
}
