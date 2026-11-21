import SwiftUI

struct ContentView: View {
    var body: some View {
        TabView {
    
            DoorView()
                .tabItem { Label("Tür", systemImage: "lock.open") }
            
            CalendarView()
                .tabItem { Label("Kalender", systemImage: "calendar") }
            
            WikiView()
                .tabItem { Label("Wiki", systemImage: "book") }
            
            Musik()
                .tabItem { Label("Musik", systemImage: "music.note") }
            
            GetraenkeView()
                .tabItem { Label("Getränke", systemImage: "cup.and.saucer") }
            
            AuthLoginView()
                .tabItem { Label("Login", systemImage: "person.crop.circle") }
            
            SettingsView()
                .tabItem { Label("Einstellungen", systemImage: "gearshape") }

            PrivacyView()
                .tabItem { Label("Datenschutz", systemImage: "hand.raised") }
        }
    }
}

#Preview {
    ContentView()
}
