import SwiftUI
import Security

// MARK: - Zertifikats-Pinning für selbstsignierte Zertifikate

final class PinnedCertSessionDelegate: NSObject, URLSessionDelegate {
    private let pinnedHost: String
    private let pinnedCert: SecCertificate?

    init(certificateResourceName: String, certificateExtension: String = "cer", pinnedHost: String) {
        self.pinnedHost = pinnedHost
        self.pinnedCert = Self.loadCertificate(name: certificateResourceName, ext: certificateExtension)
        super.init()
    }

    /// Lädt das Zertifikat – akzeptiert DER (.cer) und PEM (-----BEGIN CERTIFICATE-----).
    private static func loadCertificate(name: String, ext: String) -> SecCertificate? {
        guard let url = Bundle.main.url(forResource: name, withExtension: ext),
              var data = try? Data(contentsOf: url) else { return nil }

        if let pem = String(data: data, encoding: .utf8), pem.contains("-----BEGIN CERTIFICATE-----") {
            let base64 = pem
                .components(separatedBy: .newlines)
                .filter { !$0.hasPrefix("-----") }
                .joined()
            guard let der = Data(base64Encoded: base64) else { return nil }
            data = der
        }
        return SecCertificateCreateWithData(nil, data as CFData)
    }

    func urlSession(_ session: URLSession,
                    didReceive challenge: URLAuthenticationChallenge,
                    completionHandler: @escaping (URLSession.AuthChallengeDisposition, URLCredential?) -> Void) {

        guard challenge.protectionSpace.authenticationMethod == NSURLAuthenticationMethodServerTrust,
              let serverTrust = challenge.protectionSpace.serverTrust,
              challenge.protectionSpace.host == pinnedHost else {
            completionHandler(.performDefaultHandling, nil)
            return
        }

        // Ohne Pinning-Zertifikat niemals blind vertrauen
        guard let pinnedCert else {
            print("⚠️ Pinning: airlockng_lab.cer fehlt im Bundle")
            completionHandler(.cancelAuthenticationChallenge, nil)
            return
        }

        guard let chain = SecTrustCopyCertificateChain(serverTrust) as? [SecCertificate],
              let serverCert = chain.first else {
            print("⚠️ Pinning: keine Server-Zertifikatskette")
            completionHandler(.cancelAuthenticationChallenge, nil)
            return
        }

        let serverData = SecCertificateCopyData(serverCert) as Data
        let pinnedData = SecCertificateCopyData(pinnedCert) as Data

        // Exakter Byte-Vergleich = sicheres Pinning.
        // Damit sind SAN-/CA-Prüfung von iOS nicht nötig.
        guard serverData == pinnedData else {
            print("⚠️ Pinning: Server-Zertifikat passt NICHT zur .cer-Datei (Server-Zertifikat erneuert?)")
            completionHandler(.cancelAuthenticationChallenge, nil)
            return
        }

        print("✅ Pinning erfolgreich")
        completionHandler(.useCredential, URLCredential(trust: serverTrust))
    }
}

// MARK: - View

struct DoorView: View {
    @State private var isUnlocking = false
    @State private var lastOpened: Date?
    @State private var statusMessage: String?
    @State private var errorMessage: String?

    // Zugangsdaten werden in AppStorage gespeichert; besser wäre die Keychain
    @AppStorage("door.username") private var username: String = ""
    @AppStorage("door.token") private var token: String = ""
    @State private var showingSettings = false

    private static let host = "airlockng.lab"

    private static let pinnedDelegate = PinnedCertSessionDelegate(
        certificateResourceName: "airlockng_lab",
        pinnedHost: host
    )

    private static let pinnedSession: URLSession = {
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForRequest = 15
        config.timeoutIntervalForResource = 30
        return URLSession(configuration: config, delegate: pinnedDelegate, delegateQueue: nil)
    }()

    private enum DoorSide: String { case outer, inner }

    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                Spacer()

                Image(systemName: isUnlocking ? "lock.open.fill" : "lock.fill")
                    .font(.system(size: 80))
                    .foregroundStyle(isUnlocking ? .green : .primary)
                    .animation(.easeInOut, value: isUnlocking)

                HStack(spacing: 12) {
                    doorButton(title: "Außen öffnen", busyTitle: "Außen…", side: .outer)
                    doorButton(title: "Innen öffnen", busyTitle: "Innen…", side: .inner)
                }
                .padding(.horizontal)

                if let lastOpened {
                    Text("Zuletzt geöffnet: \(lastOpened.formatted(date: .omitted, time: .shortened))")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                if let statusMessage {
                    Text(statusMessage)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                if let errorMessage {
                    Text(errorMessage)
                        .font(.footnote)
                        .foregroundStyle(.red)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                }

                Spacer()
            }
            .navigationTitle("Tür")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showingSettings = true } label: {
                        Image(systemName: "gear")
                    }
                }
            }
            .sheet(isPresented: $showingSettings) { settingsSheet }
        }
    }

    private func doorButton(title: String, busyTitle: String, side: DoorSide) -> some View {
        Button { Task { await buzzDoor(side: side) } } label: {
            Text(isUnlocking ? busyTitle : title)
                .font(.title3.bold())
                .frame(maxWidth: .infinity)
                .padding()
                .background(isUnlocking ? Color.gray : Color.accentColor)
                .foregroundColor(.white)
                .clipShape(RoundedRectangle(cornerRadius: 14))
        }
        .disabled(isUnlocking)
    }

    private var settingsSheet: some View {
        NavigationStack {
            Form {
                Section("Zugangsdaten") {
                    TextField("Benutzername", text: $username)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled(true)
                    SecureField("Token", text: $token)
                }
                Section {
                    Button(role: .destructive) {
                        username = ""
                        token = ""
                    } label: {
                        Label("Zurücksetzen", systemImage: "trash")
                    }
                }
            }
            .navigationTitle("Einstellungen")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Schließen") { showingSettings = false }
                }
            }
        }
    }

    // MARK: - Netzwerk

    private func makeRequest(for side: DoorSide) throws -> URLRequest {
        guard let url = URL(string: "https://\(Self.host)/api/door/\(side.rawValue)/buzz") else {
            throw URLError(.badURL)
        }
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        let user = username.trimmingCharacters(in: .whitespacesAndNewlines)
        let pass = token.trimmingCharacters(in: .whitespacesAndNewlines)
        let creds = Data("\(user):\(pass)".utf8).base64EncodedString()
        req.setValue("Basic \(creds)", forHTTPHeaderField: "Authorization")
        return req
    }

    private func readableMessage(for error: Error) -> String {
        if let urlError = error as? URLError {
            switch urlError.code {
            case .cancelled:
                return "Verbindung abgebrochen – Zertifikatsprüfung fehlgeschlagen. Ist airlockng_lab.cer im Bundle und aktuell?"
            case .serverCertificateUntrusted, .serverCertificateHasBadDate,
                 .serverCertificateNotYetValid, .serverCertificateHasUnknownRoot,
                 .secureConnectionFailed:
                return "TLS-Fehler (\(urlError.code.rawValue)) – Server-Zertifikat geändert? airlockng_lab.cer aktualisieren."
            case .cannotFindHost, .dnsLookupFailed:
                return "Server \(Self.host) nicht gefunden – bitte ins Lab-WLAN wechseln."
            case .timedOut, .cannotConnectToHost, .networkConnectionLost:
                return "Server nicht erreichbar – bist du im Lab-WLAN? Falls ja: Einstellungen → Datenschutz → Lokales Netzwerk → OpenLab Augsburg einschalten."
            case .notConnectedToInternet:
                return "Keine Verbindung zum Lab-Netz – Lokales Netzwerk für die App erlaubt? (Einstellungen → Datenschutz → Lokales Netzwerk)"
            default:
                return "\(urlError.localizedDescription) (Code \(urlError.code.rawValue))"
            }
        }
        return error.localizedDescription
    }

    @MainActor
    private func buzzDoor(side: DoorSide) async {
        guard !username.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              !token.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            errorMessage = "Bitte zuerst Benutzername und Token in den Einstellungen eintragen."
            return
        }

        isUnlocking = true
        statusMessage = nil
        errorMessage = nil
        defer { isUnlocking = false }

        do {
            let request = try makeRequest(for: side)
            let (data, response) = try await Self.pinnedSession.data(for: request)

            guard let http = response as? HTTPURLResponse else { throw URLError(.badServerResponse) }
            guard (200..<300).contains(http.statusCode) else {
                errorMessage = http.statusCode == 401 || http.statusCode == 403
                    ? "Zugang verweigert (\(http.statusCode)) – Benutzername/Token prüfen."
                    : "Serverfehler (\(http.statusCode))"
                return
            }

            if let s = String(data: data, encoding: .utf8), !s.isEmpty {
                print("Buzz response: \(s)")
            }

            lastOpened = Date()
            statusMessage = side == .outer ? "Außentür wurde gebuzzert." : "Innentür wurde gebuzzert."
        } catch {
            print("Buzz failed:", error)
            errorMessage = readableMessage(for: error)
        }
    }
}

#Preview {
    DoorView()
}
