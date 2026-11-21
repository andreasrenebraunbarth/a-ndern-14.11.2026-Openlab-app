import SwiftUI
import Security

final class PinnedCertSessionDelegate: NSObject, URLSessionDelegate {
    private let pinnedCertData: Data?
    private let pinnedCommonName: String?

    init(certificateResourceName: String, certificateExtension: String = "cer", pinnedCommonName: String? = nil) {
        if let url = Bundle.main.url(forResource: certificateResourceName, withExtension: certificateExtension),
           let data = try? Data(contentsOf: url) {
            self.pinnedCertData = data
        } else {
            self.pinnedCertData = nil
        }
        self.pinnedCommonName = pinnedCommonName
        super.init()
    }

    func urlSession(_ session: URLSession, didReceive challenge: URLAuthenticationChallenge, completionHandler: @escaping (URLSession.AuthChallengeDisposition, URLCredential?) -> Void) {
        guard challenge.protectionSpace.authenticationMethod == NSURLAuthenticationMethodServerTrust,
              let serverTrust = challenge.protectionSpace.serverTrust else {
            print("Auth challenge not serverTrust or missing serverTrust; performing default handling")
            completionHandler(.performDefaultHandling, nil)
            return
        }

        // Evaluate server trust first
        var trustError: CFError?
        guard SecTrustEvaluateWithError(serverTrust, &trustError) else {
            print("Trust evaluation failed: \(String(describing: trustError))")
            completionHandler(.cancelAuthenticationChallenge, nil)
            return
        }

        // If we don't have a pinned cert, accept the evaluated trust
        guard let pinnedCertData else {
            print("No pinned certificate data found; accepting evaluated trust")
            let credential = URLCredential(trust: serverTrust)
            completionHandler(.useCredential, credential)
            return
        }

        // Extract server leaf certificate data using SecTrustCopyCertificateChain (iOS 15+)
        guard let certChain = SecTrustCopyCertificateChain(serverTrust) as? [SecCertificate],
              let serverCert = certChain.first else {
            print("Failed to get server leaf certificate from chain")
            completionHandler(.cancelAuthenticationChallenge, nil)
            return
        }
        let serverCertData = SecCertificateCopyData(serverCert) as Data

        // Compare with pinned certificate bytes
        guard serverCertData == pinnedCertData else {
            print("Pinning failed: server certificate bytes do not match pinned certificate")
            completionHandler(.cancelAuthenticationChallenge, nil)
            return
        }

        // Optional: verify common name if provided
        if let expectedCN = pinnedCommonName {
            var commonName: CFString?
            let status = SecCertificateCopyCommonName(serverCert, &commonName)
            if status != errSecSuccess || commonName as String? != expectedCN {
                print("CN mismatch. Expected: \(expectedCN), got: \(commonName as String? ?? "nil")")
                completionHandler(.cancelAuthenticationChallenge, nil)
                return
            }
        }

        // All checks passed
        completionHandler(.useCredential, URLCredential(trust: serverTrust))
    }
}

struct DoorView: View {
    @State private var isUnlocking = false
    @State private var lastOpened: Date?
    @State private var statusMessage: String?
    @State private var errorMessage: String?

    // Zugangsdaten werden in AppStorage gespeichert; alternativ Keychain verwenden
    @AppStorage("door.username") private var username: String = ""
    @AppStorage("door.token") private var token: String = ""
    @State private var showingSettings = false

    // HTTPS session with certificate pinning for airlockng.lab
    private static let pinnedDelegate = PinnedCertSessionDelegate(certificateResourceName: "airlockng_lab", pinnedCommonName: "airlockng.lab")
    private static let pinnedSession: URLSession = {
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForRequest = 15
        config.timeoutIntervalForResource = 30
        return URLSession(configuration: config, delegate: Self.pinnedDelegate, delegateQueue: nil)
    }()
   // Funkion mit apps  nur tür schreiben
    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                Spacer()

                Image(systemName: isUnlocking ? "lock.open.fill" : "lock.fill")
                    .font(.system(size: 80))
                    .foregroundStyle(isUnlocking ? .green : .primary)
                    .animation(.easeInOut, value: isUnlocking)

                HStack(spacing: 12) {
                    Button(action: { Task { await buzzDoor(side: .outer) } }) {
                        Text(isUnlocking ? "Außen…" : "Außen öffnen")
                            .font(.title3.bold())
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(isUnlocking ? Color.gray : Color.accentColor)
                            .foregroundColor(.white)
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                    }
                    .disabled(isUnlocking)

                    Button(action: { Task { await buzzDoor(side: .inner) } }) {
                        Text(isUnlocking ? "Innen…" : "Innen öffnen")
                            .font(.title3.bold())
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(isUnlocking ? Color.gray : Color.accentColor)
                            .foregroundColor(.white)
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                    }
                    .disabled(isUnlocking)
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
// Schreiben  Unter kopf nur tür
                Text("Hinweis: Verwendet HTTPS mit Zertifikats-Pinning – nur in vertrauenswürdigen Testnetzen einsetzen und Zertifikat aktuell halten.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
            }
            .navigationTitle("Tür")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showingSettings = true
                    } label: {
                        Image(systemName: "gear")
                    }
                }
            }
            .sheet(isPresented: $showingSettings) {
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
                            Button("Schließen") {
                                showingSettings = false
                            }
                        }
                    }
                }
            }
        }
    }

    private enum DoorSide: String { case outer = "outer", inner = "inner" }

    private func buzzURL(for side: DoorSide) -> URL? {
        URL(string: "https://airlockng.lab/api/door/\(side.rawValue)/buzz")
    }

    @MainActor
    private mutating func setStateForStart() {
        isUnlocking = true
        statusMessage = nil
        errorMessage = nil
    }

    @MainActor
    private mutating func setStateForFinish(success: Bool) {
        isUnlocking = false
        if success { lastOpened = Date() }
    }

    private func basicAuthHeader(username: String, token: String) -> String {
        let creds = "\(username):\(token)"
        let data = Data(creds.utf8)
        return "Basic " + data.base64EncodedString()
    }

    private func makeRequest(for side: DoorSide) throws -> URLRequest {
        guard let url = buzzURL(for: side) else { throw URLError(.badURL) }
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue(basicAuthHeader(username: username, token: token), forHTTPHeaderField: "Authorization")
        return req
    }

    private func handleHTTPResponse(_ response: URLResponse) throws {
        guard let http = response as? HTTPURLResponse else { throw URLError(.badServerResponse) }
        guard (200..<300).contains(http.statusCode) else {
            throw NSError(domain: "Door", code: http.statusCode, userInfo: [NSLocalizedDescriptionKey: "Serverfehler (\(http.statusCode))"])
        }
    }

    private mutating func updateStatus(for side: DoorSide) {
        switch side {
        case .outer: statusMessage = "Außentür wurde gebuzzert."
        case .inner: statusMessage = "Innentür wurde gebuzzert."
        }
    }

    private mutating func reportError(_ error: Error) {
        errorMessage = (error as NSError).localizedDescription
        
    }

    private func logNetwork(_ data: Data) {
        if let s = String(data: data, encoding: .utf8), !s.isEmpty {
            print("Buzz response: \(s)")
        }
    }

    @MainActor
    private func buzzDoor(side: DoorSide) async {
        await MainActor.run {
            // Start state
            isUnlocking = true
            statusMessage = nil
            errorMessage = nil
        }
        do {
            let request = try makeRequest(for: side)
            let session = Self.pinnedSession
            let (data, response) = try await session.data(for: request)
            try handleHTTPResponse(response)
            logNetwork(data)
            await MainActor.run {
                // Finish success
                isUnlocking = false
                lastOpened = Date()
                switch side {
                case .outer:
                    statusMessage = "Außentür wurde gebuzzert."
                case .inner:
                    statusMessage = "Innentür wurde gebuzzert."
                }
            }
        } catch {
            await MainActor.run {
                // Finish failure
                isUnlocking = false
                errorMessage = (error as NSError).localizedDescription
                print("Buzz failed:", (error as NSError).localizedDescription)
            }
         }
    }
}

#Preview {
    DoorView()
}
