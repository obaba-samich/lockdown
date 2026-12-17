import SwiftUI
import FamilyControls

/// List of presets: tap to edit, swipe to delete, + to add.
struct PresetListView: View {
    @EnvironmentObject private var model: LockModel
    @Environment(\.dismiss) private var dismiss
    @State private var path: [UUID] = []

    var body: some View {
        NavigationStack(path: $path) {
            List {
                ForEach(model.presets) { preset in
                    NavigationLink(value: preset.id) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(preset.name)
                            Text(preset.summary)
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                .onDelete { model.deletePresets(at: $0) }
            }
            .navigationTitle("Presets")
            .navigationDestination(for: UUID.self) { id in
                if let i = model.presets.firstIndex(where: { $0.id == id }) {
                    PresetEditor(preset: $model.presets[i])
                }
            }
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        path.append(model.addPreset().id)
                    } label: {
                        Image(systemName: "plus")
                    }
                    .accessibilityLabel("Add preset")
                }
            }
        }
    }
}

/// Edit one preset: name, what it blocks, what always stays allowed.
struct PresetEditor: View {
    @Binding var preset: Preset
    @State private var pickingBlock = false
    @State private var pickingAllow = false

    var body: some View {
        Form {
            Section("Name") {
                TextField("Social media", text: $preset.name)
            }
            Section {
                Toggle("Block everything", isOn: $preset.blockEverything)
                if !preset.blockEverything {
                    Button {
                        pickingBlock = true
                    } label: {
                        HStack {
                            Text("Choose what to block")
                            Spacer()
                            Text(blockCount).foregroundStyle(.secondary)
                        }
                    }
                    .familyActivityPicker(isPresented: $pickingBlock, selection: $preset.block)
                }
            } header: {
                Text("Block")
            } footer: {
                Text(preset.blockEverything
                     ? "Every app and website is blocked, except the ones below."
                     : "Pick whole categories (like Social) and/or single apps and websites.")
            }
            Section {
                Button {
                    pickingAllow = true
                } label: {
                    HStack {
                        Text("Choose allowed apps")
                        Spacer()
                        Text(allowCount).foregroundStyle(.secondary)
                    }
                }
                .familyActivityPicker(isPresented: $pickingAllow, selection: $preset.allow)
            } header: {
                Text("Always allowed")
            } footer: {
                Text("These stay usable even if they're in a blocked category. For example, block Social but allow Messages.")
            }
        }
        .navigationTitle(preset.name.isEmpty ? "Preset" : preset.name)
        .navigationBarTitleDisplayMode(.inline)
    }

    private var blockCount: String {
        let n = preset.block.categoryTokens.count + preset.block.applicationTokens.count + preset.block.webDomainTokens.count
        return n == 0 ? "None" : "\(n)"
    }

    private var allowCount: String {
        let n = preset.allow.applicationTokens.count + preset.allow.webDomainTokens.count
        return n == 0 ? "None" : "\(n)"
    }
}
