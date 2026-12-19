import SwiftUI
import FamilyControls

struct ContentView: View {
    @EnvironmentObject private var model: LockModel
    @Environment(\.scenePhase) private var scenePhase
    @State private var duration: TimeInterval = 30 * 60
    @State private var confirming = false
    @State private var editingPresets = false

    private let tick = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        VStack(spacing: 32) {
            if !model.authorized {
                permissionView
            } else if let end = model.endDate {
                lockedView(until: end)
            } else {
                setupView
            }
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .onReceive(tick) { _ in if model.isLocked { model.refresh() } }
        .onChange(of: scenePhase) { _, phase in if phase == .active { model.refresh() } }
        .alert("Something went wrong", isPresented: Binding(
            get: { model.errorText != nil },
            set: { if !$0 { model.errorText = nil } }
        )) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(model.errorText ?? "")
        }
    }

    private var permissionView: some View {
        VStack(spacing: 20) {
            Image(systemName: "lock.shield")
                .font(.system(size: 72))
            Text("Lockdown")
                .font(.largeTitle.bold())
            Text("Lockdown uses Screen Time to block your apps until the timer ends. Allow access to get started.")
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
            Button {
                Task { await model.requestPermission() }
            } label: {
                if model.requestingPermission {
                    ProgressView()
                } else {
                    Text("Allow Screen Time access")
                }
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .disabled(model.requestingPermission)
        }
    }

    private var setupView: some View {
        VStack(spacing: 32) {
            Text("Lock for")
                .font(.title2.bold())
            CountdownPicker(duration: $duration)
                .frame(height: 216)
            presetRow
            Button {
                confirming = true
            } label: {
                Label("Lock for \(Self.format(duration))", systemImage: "lock.fill")
                    .font(.title2.bold())
                    .frame(maxWidth: .infinity, minHeight: 56)
            }
            .buttonStyle(.borderedProminent)
            .tint(.red)
            .disabled(duration < 60)
        }
        // A sheet instead of an alert: alerts freeze their text when shown, but the wheel only
        // reports its value once it stops spinning, so the text must be able to update.
        .sheet(isPresented: $confirming) {
            confirmSheet
                .presentationDetents([.height(360)])
        }
    }

    private var presetRow: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Picker("Preset", selection: $model.selectedPresetID) {
                    ForEach(model.presets) { preset in
                        Text(preset.name).tag(Optional(preset.id))
                    }
                }
                .pickerStyle(.menu)
                .labelsHidden()
                Text(model.selectedPreset?.summary ?? "")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .padding(.leading, 12)
            }
            Spacer()
            Button("Edit") { editingPresets = true }
                .buttonStyle(.bordered)
        }
        .sheet(isPresented: $editingPresets) {
            PresetListView()
                .environmentObject(model)
        }
    }

    private var confirmSheet: some View {
        VStack(spacing: 16) {
            Text("Lock for \(Self.format(duration))?")
                .font(.title2.bold())
            if let name = model.selectedPreset?.name {
                Label(name, systemImage: "square.stack")
                    .foregroundStyle(.secondary)
            }
            Text("There's no going back. Your apps stay blocked until \(LockModel.endDate(for: duration).formatted(date: .omitted, time: .shortened)).")
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
            Button(role: .destructive) {
                confirming = false
                model.lock(for: duration)
            } label: {
                Label("Lock", systemImage: "lock.fill")
                    .font(.title3.bold())
                    .frame(maxWidth: .infinity, minHeight: 50)
            }
            .buttonStyle(.borderedProminent)
            .tint(.red)
            .disabled(duration < 60)
            Button("Cancel") { confirming = false }
        }
        .padding(24)
    }

    private func lockedView(until end: Date) -> some View {
        VStack(spacing: 16) {
            Image(systemName: "lock.fill")
                .font(.system(size: 64))
                .foregroundStyle(.red)
            Text(timerInterval: Date()...max(end, Date()), countsDown: true)
                .font(.system(size: 64, weight: .bold, design: .rounded))
                .monospacedDigit()
            Text("Locked until \(end.formatted(date: .omitted, time: .shortened))")
                .foregroundStyle(.secondary)
        }
    }

    static func format(_ t: TimeInterval) -> String {
        let m = Int(t) / 60
        let h = m / 60, mm = m % 60
        if h == 0 { return "\(mm) min" }
        return mm == 0 ? "\(h) h" : "\(h) h \(mm) min"
    }
}
