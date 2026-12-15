import SwiftUI

struct CompanionSettingsView: View {
    @EnvironmentObject var companionStore: CompanionStore
    @EnvironmentObject var preferences: AppPreferences
    @State private var name = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Companion").font(.largeTitle.bold())
            CompanionView(size: 72)
            Form {
                TextField("Name", text: $name)
                    .onSubmit { companionStore.setName(name) }
                Button("Save name") { companionStore.setName(name) }
                Picker("Appearance", selection: Binding(
                    get: { companionStore.profile?.appearanceID ?? "default" },
                    set: { companionStore.setAppearance($0) }
                )) {
                    Text("Default").tag("default")
                    Text("Mint").tag("mint")
                    Text("Amber").tag("amber")
                }
                Toggle("Automatic holiday outfits", isOn: $preferences.holidayOutfits)
                    .onChange(of: preferences.holidayOutfits) { _, on in
                        companionStore.applyHolidayOutfitIfNeeded(preferencesHolidayEnabled: on)
                    }
                Picker("Manual outfit", selection: Binding(
                    get: { companionStore.profile?.outfit ?? .none },
                    set: { companionStore.setOutfit($0) }
                )) {
                    ForEach(HolidayOutfit.allCases, id: \.self) { o in
                        Text(o.rawValue).tag(o)
                    }
                }
                Stepper("Hunger quiet cooldown \(preferences.hungerCooldownMinutes) min", value: $preferences.hungerCooldownMinutes, in: 5...180)
            }
            .formStyle(.grouped)
        }
        .onAppear { name = companionStore.profile?.name ?? "BOO" }
    }
}
