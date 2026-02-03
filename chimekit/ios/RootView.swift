import SwiftUI

struct RootView: View {
    @StateObject private var model = ChimeKitModel()

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("ChimeKit")
                        .font(.system(size: 28, weight: .semibold, design: .rounded))
                    Text("Make Tesla-ready lock sounds in under a minute.")
                        .font(.system(size: 15, weight: .regular))
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                PrimaryButton(title: model.importState.title) {
                    model.requestImport()
                }

                if let clip = model.clip {
                    NavigationLink {
                        EditorView(model: model)
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(clip.displayName)
                                    .font(.system(size: 16, weight: .semibold))
                                Text(model.mode.label)
                                    .font(.system(size: 13))
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                                .foregroundStyle(.secondary)
                        }
                        .padding(14)
                        .background(.thinMaterial)
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                }

                NavigationLink {
                    TeslaGuideView()
                } label: {
                    Text("Tesla USB + Lock Sound guide")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(.secondary)
                        .padding(.top, 8)
                }

                Spacer()
            }
            .padding(16)
            .background(Color(.systemGroupedBackground))
            .navigationTitle("")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Picker("Mode", selection: $model.mode) {
                            ForEach(ChimeMode.allCases) { mode in
                                Text(mode.label).tag(mode)
                            }
                        }
                    } label: {
                        Image(systemName: "slider.horizontal.3")
                    }
                }
            }
        }
        .sheet(isPresented: $model.isShowingImporter) {
            ImporterView { url in
                model.load(url: url)
            }
        }
    }
}

#Preview {
    RootView()
}
