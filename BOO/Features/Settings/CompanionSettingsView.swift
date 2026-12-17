import SwiftUI

struct CompanionSettingsView: View {
    @EnvironmentObject var companionStore: CompanionStore
    @EnvironmentObject var preferences: AppPreferences
    @State private var name = ""

    private var currentLook: String { companionStore.profile?.appearanceID ?? "default" }
    private var currentOutfit: HolidayOutfit { companionStore.profile?.outfit ?? .none }
    private let grid = [GridItem(.adaptive(minimum: 92, maximum: 130), spacing: 10)]

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Companion").font(.largeTitle.bold())
            HStack(spacing: 16) {
                CompanionFace(look: CompanionLook(rawValue: currentLook) ?? .boo, size: 84, outfit: currentOutfit)
                VStack(alignment: .leading, spacing: 6) {
                    TextField("Name", text: $name).textFieldStyle(.roundedBorder).onSubmit { companionStore.setName(name) }
                    Button("Save name") { companionStore.setName(name) }
                }
            }
            VStack(alignment: .leading, spacing: 8) {
                Text("Choose a companion").font(.headline)
                ScrollView(.horizontal) {
                    HStack(spacing: 10) {
                        ForEach(CompanionLook.allCases) { look in
                            tile(selected: currentLook == look.rawValue, label: look.title) {
                                CompanionFace(look: look, size: 52, outfit: currentOutfit)
                            } action: { companionStore.setAppearance(look.rawValue) }
                            .frame(width: 100)
                        }
                    }
                    .padding(.horizontal, 4).padding(.vertical, 4)
                }
            }
            gallery("Outfit") {
                ForEach(HolidayOutfit.allCases, id: \.self) { o in
                    tile(selected: currentOutfit == o, label: o.title) {
                        CompanionFace(look: CompanionLook(rawValue: currentLook) ?? .boo, size: 44, outfit: o)
                            .padding(.top, 14)
                    } action: { companionStore.setOutfit(o) }
                }
            }
            Form {
                Toggle("Automatic holiday outfits", isOn: $preferences.holidayOutfits)
                    .onChange(of: preferences.holidayOutfits) { _, on in
                        companionStore.applyHolidayOutfitIfNeeded(preferencesHolidayEnabled: on)
                    }
                Stepper("Hunger quiet cooldown \(preferences.hungerCooldownMinutes) min", value: $preferences.hungerCooldownMinutes, in: 5...180)
            }
            .formStyle(.grouped)
            .scrollDisabled(true)
        }
        .onAppear { name = companionStore.profile?.name ?? "BOO" }
    }

    private func gallery<C: View>(_ title: String, @ViewBuilder _ content: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.headline)
            LazyVGrid(columns: grid, spacing: 10, content: content)
        }
    }

    private func tile<P: View>(selected: Bool, label: String, @ViewBuilder preview: () -> P, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 6) {
                preview().frame(height: 64)
                Text(label).font(.caption.weight(selected ? .bold : .regular))
            }
            .frame(maxWidth: .infinity).padding(.vertical, 8)
            .background(RoundedRectangle(cornerRadius: 12).fill(Color.primary.opacity(selected ? 0.1 : 0.04)))
            .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(Color.accentColor, lineWidth: selected ? 2 : 0))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}
