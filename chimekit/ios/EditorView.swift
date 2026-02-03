import SwiftUI

struct EditorView: View {
    @ObservedObject var model: ChimeKitModel

    @State private var name: String = ""
    @State private var validation: FilenameValidator.Result = .ok

    var body: some View {
        VStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 6) {
                Text(model.mode.label)
                    .font(.system(size: 18, weight: .semibold))
                Text("Keep it short. Tesla shows the first five sounds alphabetically.")
                    .font(.system(size: 13))
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            // MVP: no waveform yet; this is the trim/export shell.
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(.thinMaterial)
                .frame(height: 160)
                .overlay(
                    VStack(spacing: 8) {
                        Text("Trim & preview")
                            .font(.system(size: 14, weight: .semibold))
                        Text("(Coming next: scrub + start/end handles)")
                            .font(.system(size: 12))
                            .foregroundStyle(.secondary)
                    }
                )

            VStack(alignment: .leading, spacing: 12) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Loudness")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.secondary)

                    Picker("Loudness", selection: $model.loudness) {
                        ForEach(LoudnessPreset.allCases) { p in
                            Text(p.label).tag(p)
                        }
                    }
                    .pickerStyle(.segmented)

                    Text("Adds +\(Int(model.loudness.gainDb)) dB after normalization.")
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                }

                Divider().opacity(0.4)

                Text("Filename")

                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.secondary)

                TextField("e.g. 01_lock_chime", text: $name)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled(true)
                    .padding(12)
                    .background(.thinMaterial)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .onChange(of: name) { _, newValue in
                        validation = FilenameValidator.validate(newValue)
                    }

                Text(validation.message)
                    .font(.system(size: 12))
                    .foregroundStyle(validation.isOk ? .secondary : .red)
            }

            PrimaryButton(title: "Export") {
                // Next step: run AudioPipeline -> create file -> share sheet
            }
            .disabled(!validation.isOk || name.isEmpty)

            Spacer()
        }
        .padding(16)
        .navigationTitle("Edit")
        .onAppear {
            if name.isEmpty {
                name = suggestedName
                validation = FilenameValidator.validate(name)
            }
        }
    }

    private var suggestedName: String {
        let base = model.clip?.displayName ?? "sound"
        // Tesla-safe default: replace spaces
        return base
            .replacingOccurrences(of: " ", with: "_")
            .prefix(48)
            .description
    }
}
