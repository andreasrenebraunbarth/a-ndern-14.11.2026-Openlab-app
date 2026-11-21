import SwiftUI

struct PrivacyView: View {
    // Replace with your real privacy policy URL if available
    private let policyURL = URL(string: "https://example.com/datenschutz")!

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Datenschutz")
                    .font(.largeTitle)
                    .bold()

                Text("Wir nehmen den Schutz deiner Daten ernst. In dieser App werden nur die für die Nutzung notwendigen Daten verarbeitet. Bei einer Anmeldung werden deine Zugangsdaten ausschließlich zur Authentifizierung verwendet und nicht im Klartext gespeichert.")

                Group {
                    Text("Grundsätze:")
                        .font(.headline)
                    Bullet("Datenminimierung: Wir erheben nur notwendige Daten.")
                    Bullet("Transparenz: Wir informieren über Art, Zweck und Umfang der Verarbeitung.")
                    Bullet("Sicherheit: Transportverschlüsselung (HTTPS) und sichere Speicherung.")
                }

                Group {
                    Text("Deine Rechte:")
                        .font(.headline)
                    Bullet("Auskunft, Berichtigung, Löschung und Einschränkung der Verarbeitung.")
                    Bullet("Widerruf von Einwilligungen mit Wirkung für die Zukunft.")
                }

                Link(destination: policyURL) {
                    Label("Zur vollständigen Datenschutzerklärung", systemImage: "link")
                }
                .buttonStyle(.bordered)
                .padding(.top)
            }
            .padding()
        }
        .navigationTitle("Datenschutz")
    }
}

private struct Bullet: View {
    let text: String
    init(_ text: String) { self.text = text }
    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Image(systemName: "circle.fill").font(.system(size: 6))
            Text(text)
        }
    }
}

#Preview {
    NavigationStack { PrivacyView() }
}
