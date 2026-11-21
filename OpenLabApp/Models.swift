import Foundation

// MARK: - Mitglieder

struct Member: Identifiable, Hashable {
    let id = UUID()
    let name: String
    let role: String
    let status: MemberStatus
    let memberSince: Date
}

enum MemberStatus: String {
    case active = "Aktiv"
    case supporting = "Fördermitglied"
    case inactive = "Inaktiv"
}

// MARK: - Kalender

struct CalendarEvent: Identifiable, Hashable {
    let id = UUID()
    let title: String
    let date: Date
    let location: String
    let details: String
}

// MARK: - Wiki

struct WikiArticle: Identifiable, Hashable {
    let id = UUID()
    let title: String
    let summary: String
    let content: String
}

// MARK: - Mock Data
// Ersetze diese Quellen später durch echte API-/WebDAV-/Nextcloud-Aufrufe.

enum MockData {
    static let members: [Member] = [
    ]

    static let events: [CalendarEvent] = [
        CalendarEvent(title: "Offener Donnerstag", date: Date().addingTimeInterval(86_400), location: "Bäckergasse 32", details: "Jeden Donnerstag ab 19 Uhr, offen für alle."),
        CalendarEvent(title: "3D-Druck Stammtisch", date: Date().addingTimeInterval(2 * 86_400), location: "Bäckergasse 32", details: "Austausch rund um 3D-Drucker, dienstags ab 19 Uhr."),
        CalendarEvent(title: "Plenum", date: Date().addingTimeInterval(7 * 86_400), location: "Bäckergasse 32", details: "Erster Mittwoch im Monat, ab 20 Uhr."),
        CalendarEvent(title: "VermachterDatenfunk im ISM-Band", date: Date().addingTimeInterval(14 * 86_400), location: "Bäckergasse 32", details: "Jeden 2 Donnerstag im Monat treffen sich alle 19 Uhr im ISM-Band.")
        
    ]
    

    static let wikiArticles: [WikiArticle] = [
        WikiArticle(title: "Netzwerk & WLAN", summary: "Zugang zum OpenLab-WLAN", content: "SSID und Zugangsdaten hängen im Space aus, alternativ im internen Wiki."),
        WikiArticle(title: "Getränke", summary: "Was kann ich trinken hier?", content: "Hier gibt es Getränke: Bier (alkoholfrei), Apfelschorle, Cola, Eistee, Club-Mate, Mio-Mate."),
        WikiArticle(title: "Mitgliedschaft", summary: "Wie werde ich Mitglied?", content: "Komm einfach an einem offenen Donnerstag vorbei und sprich mit dem Vorstand."),
        WikiArticle(title: "Anreise", summary: "Wie komme ich hierher?", content: "Der Weg ist gut ausgebaut, aber bitte mit dem Fahrrad fahren. Es gibt auch ein Fahrrad-Sharing-System."),
    ]
    
}

