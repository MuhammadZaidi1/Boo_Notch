import SwiftUI

struct BuddyPassSettingsView: View {
    @EnvironmentObject var buddyPass: BuddyPassService
    @EnvironmentObject var companionStore: CompanionStore

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Buddy Pass").font(.largeTitle.bold())
            BuddyPassView()
                .environmentObject(companionStore)
                .environmentObject(buddyPass)
            Text("Shared images use aggregate metrics only by default (no private task/meeting titles).")
                .foregroundStyle(.secondary)
        }
    }
}
