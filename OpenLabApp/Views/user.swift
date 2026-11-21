//
//  user.swift
//  OpenLabApp
//
//  Created by deas on 25.08.26.
//

import SwiftUI

// MARK: - Auth Manager
@MainActor
final class AuthManager: ObservableObject {
    @Published var isAuthenticated: Bool = false
    @Published var isLoading: Bool = false
    @Published var errorMessage: String?

    // Mock sign-in. Replace with real API/Keychain as needed.
    func signIn(email: String, password: String) async {
        errorMessage = nil
        guard validate(email: email, password: password) else {
            errorMessage = "Bitte gültige Zugangsdaten eingeben."
            return
        }
        isLoading = true
        defer { isLoading = false }
        try? await Task.sleep(nanoseconds: 800_000_000) // simulate network

        if email.lowercased() == "demo@openlab.app" && password == "passwort" {
            isAuthenticated = true
        } else {
            errorMessage = "E-Mail oder Passwort ist falsch."
        }
    }

    func signOut() {
        isAuthenticated = false
    }

    private func validate(email: String, password: String) -> Bool {
        guard !email.isEmpty, !password.isEmpty else { return false }
        // very basic email check
        return email.contains("@") && email.contains(".")
    }
}

// MARK: - Login View
struct LoginView: View {
    @StateObject private var auth = AuthManager()
    @State private var email: String = ""
    @State private var password: String = ""
    @FocusState private var focusedField: Field?

    enum Field { case email, password }

    var body: some View {
        Group {
            if auth.isAuthenticated {
                LoggedInView(auth: auth)
            } else {
                form
            }
        }
        .animation(.default, value: auth.isAuthenticated)
    }

    private var form: some View {
        VStack(spacing: 24) {
            Text("Anmelden")
                .font(.largeTitle).bold()

            VStack(spacing: 12) {
                TextField("E-Mail", text: $email)
                    .textContentType(.emailAddress)
                    .keyboardType(.emailAddress)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .focused($focusedField, equals: .email)
                    .submitLabel(.next)
                    .onSubmit { focusedField = .password }
                    .padding(12)
                    .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 12))

                SecureField("Passwort", text: $password)
                    .textContentType(.password)
                    .focused($focusedField, equals: .password)
                    .submitLabel(.go)
                    .onSubmit { Task { await signIn() } }
                    .padding(12)
                    .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 12))
            }

            if let message = auth.errorMessage {
                Text(message)
                    .foregroundStyle(.red)
                    .font(.footnote)
            }

            Button {
                Task { await signIn() }
            } label: {
                HStack {
                    if auth.isLoading { ProgressView().tint(.white) }
                    Text("Einloggen")
                        .bold()
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(Color.accentColor, in: RoundedRectangle(cornerRadius: 12))
                .foregroundStyle(.white)
            }
            .disabled(auth.isLoading)

            Spacer()
        }
        .padding()
        .onAppear { focusedField = .email }
    }

    private func signIn() async {
        await auth.signIn(email: email.trimmingCharacters(in: .whitespacesAndNewlines),
                          password: password)
    }
}

// MARK: - Logged In Placeholder
struct LoggedInView: View {
    @ObservedObject var auth: AuthManager

    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "person.crop.circle.fill")
                .font(.system(size: 64))
                .foregroundStyle(.tint)
            Text("Willkommen!")
                .font(.title2)
            Button("Abmelden") { auth.signOut() }
                .buttonStyle(.borderedProminent)
        }
        .padding()
        .navigationTitle("Benutzer")
    }
}

#Preview {
    NavigationStack { LoginView() }
}
