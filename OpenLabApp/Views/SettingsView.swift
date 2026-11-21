import SwiftUI

struct SettingsView: View {
    var body: some View {
        NavigationView {
            List {
                Text("Account")
                Text("Notifications")
                Text("Musik-Player")
                Text("About")
            }
            .navigationTitle("Einstellungen")
        }
    }
}

#Preview {
    SettingsView()
}
