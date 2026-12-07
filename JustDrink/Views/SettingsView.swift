//
// SettingsView.swift
// JustDrink
//
// Settings, opened from the gear on the main screen. Today it holds the Apple Health switch.
//

import SwiftUI
import SwiftData

struct SettingsView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase
    @State private var status: HealthStatus = HealthManager.shared.status
    @State private var isWorking = false
    @ScaledMetric(relativeTo: .headline) private var iconSide: CGFloat = 44

    // On while saving, and while waiting for Health's permission, so the footer can say what's missing
    private var isOn: Binding<Bool> {
        Binding(
            get: { status == .on || status == .notAllowed },
            set: { newValue in
                if newValue {
                    turnOn()
                } else {
                    HealthManager.shared.turnOff()
                    refresh()
                }
            }
        )
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Toggle(isOn: isOn) {
                        HStack(spacing: 14) {
                            Image(systemName: "heart.fill")
                                .font(.rounded(.title3, weight: .semibold))
                                .foregroundStyle(.pink)
                                .frame(width: iconSide, height: iconSide)
                                .background(RoundedRectangle(cornerRadius: iconSide * 0.3, style: .continuous).fill(Color.pink.opacity(0.14)))
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Apple Health")
                                    .font(.rounded(.headline, weight: .heavy))
                                    .foregroundStyle(Theme.ink)
                                Text("Save each drink to Health")
                                    .font(.rounded(.subheadline, weight: .bold))
                                    .foregroundStyle(Theme.ink2)
                            }
                        }
                    }
                    .disabled(status == .unavailable || isWorking)
                } footer: {
                    Text(footer)
                        .font(.rounded(.subheadline, weight: .bold))
                        .foregroundStyle(status == .notAllowed && !isWorking ? Theme.warm : Theme.ink2)
                        .contentTransition(.interpolate)
                        .padding(.top, 6)
                }
                .listRowBackground(Theme.card)
            }
            .font(.rounded(.body, weight: .bold))
            .scrollContentBackground(.hidden)
            .background(Theme.ground)
            .animation(.default, value: status)
            .animation(.default, value: isWorking)
            .navigationTitle("Settings")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close", systemImage: "xmark") {
                        dismiss()
                    }
                }
            }
            .onAppear(perform: refresh)
            // Coming back from the Health app, where permission may have changed
            .onChange(of: scenePhase) { _, newPhase in
                if newPhase == .active {
                    refresh()
                }
            }
        }
    }

    private var footer: String {
        if isWorking {
            return "Adding your drinks to Apple Health…"
        }
        switch status {
        case .unavailable:
            return "Apple Health isn't available on this device."
        case .off:
            return "Saves each drink you log to Water in Apple Health, starting with the drinks already in your log. Just Drink only adds water there and never reads your health data."
        case .on:
            return "Drinks you log, edit or delete here update Water in Apple Health. Just Drink only adds water there and never reads your health data."
        case .notAllowed:
            return "Just Drink isn't allowed to save water to Health yet. To allow it, open the Health app, tap your picture, then Apps, then Just Drink."
        }
    }

    private func turnOn() {
        isWorking = true
        Task {
            await HealthManager.shared.turnOn(context: modelContext)
            isWorking = false
            refresh()
        }
    }

    // Reads the switch and Health's permission again, and copies the log if permission arrived since
    private func refresh() {
        status = HealthManager.shared.status
        guard status == .on, !isWorking else { return }
        Task {
            await HealthManager.shared.copyIfNeeded(context: modelContext)
        }
    }
}

#Preview {
    SettingsView()
        .modelContainer(for: DrinkRecord.self, inMemory: true)
}
