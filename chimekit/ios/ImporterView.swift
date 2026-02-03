import SwiftUI
import UniformTypeIdentifiers

struct ImporterView: View {
    @ObservedObject var model: ChimeKitModel
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        DocumentPicker(model: model, onDismiss: { dismiss() })
    }
}

struct DocumentPicker: UIViewControllerRepresentable {
    @ObservedObject var model: ChimeKitModel
    let onDismiss: () -> Void
    
    func makeUIViewController(context: Context) -> UIDocumentPickerViewController {
        let types: [UTType] = [
            .audio,
            UTType(filenameExtension: "mp3")!,
            UTType(filenameExtension: "wav")!,
            UTType(filenameExtension: "m4a")!,
            UTType(filenameExtension: "aac")!
        ]
        
        let picker = UIDocumentPickerViewController(forOpeningContentTypes: types, asCopy: true)
        picker.allowsMultipleSelection = false
        picker.delegate = context.coordinator
        
        // SpaceX dark theme for the picker
        picker.overrideUserInterfaceStyle = .dark
        
        return picker
    }
    
    func updateUIViewController(_ uiViewController: UIDocumentPickerViewController, context: Context) {}
    
    func makeCoordinator() -> Coordinator {
        Coordinator(model: model, onDismiss: onDismiss)
    }
    
    final class Coordinator: NSObject, UIDocumentPickerDelegate {
        let model: ChimeKitModel
        let onDismiss: () -> Void
        
        init(model: ChimeKitModel, onDismiss: @escaping () -> Void) {
            self.model = model
            self.onDismiss = onDismiss
        }
        
        func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
            guard let url = urls.first else { return }
            
            Task {
                await model.loadAudio(from: url)
                await MainActor.run {
                    onDismiss()
                }
            }
        }
        
        func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
            onDismiss()
        }
    }
}
